import express from "express";

import { unifiedSearch } from "../services/searchAggregator.js";
import { resolvePlayback } from "../services/resolver.js";
import { getLyrics, getRelated, getSongById } from "../services/jiosaavn.js";
import { fetchLyrics } from "../services/lrclib.js";
import { db } from "../db/database.js";
import {
  searchPodcastsUnified,
  getPodcastUnified,
} from "../services/podcastService.js";
import { requireAuth } from "../services/auth.js";
import { getHistory, addHistory } from "../services/history.js";

// Cached lookup of a song's metadata (title/artist/album/duration) by id.
const songMetaStmt = db.prepare(
  "SELECT title, artist, album, duration_ms FROM songs WHERE id = ? OR saavn_id = ? LIMIT 1"
);

const router = express.Router();

/** GET /api/search?q= -> { songs, albums, artists, playlists, podcasts } */
router.get("/search", async (req, res) => {
  try {
    const q = (req.query.q || "").toString().trim();
    res.json(await unifiedSearch(q));
  } catch (err) {
    console.error("[api/search]", err.message);
    res.status(500).json({ error: err.message });
  }
});

/**
 * GET /api/play?id=&artist=&title=
 *   -> { streamUrl, source, latencyMs }
 * Pipeline: local cache -> JioSaavn -> yt-dlp.
 */
router.get("/play", async (req, res) => {
  try {
    const id = (req.query.id || "").toString().trim() || undefined;
    const artist = (req.query.artist || "").toString().trim();
    const title = (req.query.title || "").toString().trim();

    if (!id && !title) {
      return res.status(400).json({ error: "Missing id or title" });
    }

    const result = await resolvePlayback({ id, artist, title });
    if (!result) return res.status(404).json({ error: "No audio source found" });

    let streamUrl = result.streamUrl;
    if (result.source === "cache" && result.cacheFile) {
      const base = `${req.protocol}://${req.get("host")}`;
      streamUrl = `${base}/cache/audio/${result.cacheFile.split(/[\\/]/).pop()}`;
    }

    res.json({
      streamUrl,
      source: result.source,
      latencyMs: Math.round(result.latencyMs),
    });
  } catch (err) {
    console.error("[api/play]", err.message);
    res.status(500).json({ error: err.message });
  }
});

/** GET /api/related?id=&artist=&title= -> [ Track ] for autoplay radio */
router.get("/related", async (req, res) => {
  try {
    const id = (req.query.id || "").toString().trim() || undefined;
    const artist = (req.query.artist || "").toString().trim();
    const title = (req.query.title || "").toString().trim();
    res.json(await getRelated({ id, artist, title }));
  } catch (err) {
    console.error("[api/related]", err.message);
    res.json([]);
  }
});

/**
 * GET /api/lyrics?id=&artist=&title=&album=&duration=&source=
 *   -> { plain, snippet, synced }
 *
 * The app shows two tabs, fetched independently:
 *   source=jiosaavn -> fast plain lyrics (default "Lyrics" tab)
 *   source=lrclib   -> time-synced karaoke lyrics ("Synced" tab)
 * With no `source` it returns JioSaavn first, then lrclib (legacy behaviour).
 *
 * Results are cached in-memory (per source) so reopening is instant. When only
 * `id` is given, metadata is resolved from the local DB / JioSaavn so lrclib
 * has artist/title to search with.
 */

// Small in-memory lyrics cache (keyed by source|id|artist|title). Avoids
// re-hitting the slow lrclib endpoint for a song the user reopens.
const lyricsCache = new Map();
const LYRICS_CACHE_MAX = 500;

function cacheLyrics(key, value) {
  if (lyricsCache.size >= LYRICS_CACHE_MAX) {
    lyricsCache.delete(lyricsCache.keys().next().value);
  }
  lyricsCache.set(key, value);
}

router.get("/lyrics", async (req, res) => {
  try {
    const raw = (req.query.id || "").toString().trim();
    let artist = (req.query.artist || "").toString().trim();
    let title = (req.query.title || "").toString().trim();
    let album = (req.query.album || "").toString().trim();
    let duration = parseInt(req.query.duration, 10) || 0; // seconds
    const source = (req.query.source || "").toString().trim().toLowerCase();

    const saavnId = raw.startsWith("jiosaavn:")
      ? raw.slice("jiosaavn:".length)
      : raw;

    if (!raw && !title) {
      return res.status(400).json({ error: "Missing id or title" });
    }

    const cacheKey = `${source || "both"}|${raw}|${artist.toLowerCase()}|${title.toLowerCase()}`;
    if (lyricsCache.has(cacheKey)) {
      const cached = lyricsCache.get(cacheKey);
      if (cached) return res.json(cached);
      return res.status(404).json({ error: "No lyrics found" });
    }

    const notFound = () => {
      cacheLyrics(cacheKey, null);
      return res.status(404).json({ error: "No lyrics found" });
    };

    // --- JioSaavn (plain) -----------------------------------------------------
    // Used for source=jiosaavn and the legacy "both" mode (tried first).
    if (source === "jiosaavn" || source === "") {
      if (saavnId) {
        try {
          const jio = await getLyrics(saavnId);
          if (jio && jio.plain) {
            const payload = {
              plain: jio.plain,
              snippet: jio.snippet || "",
              synced: null,
            };
            cacheLyrics(cacheKey, payload);
            return res.json(payload);
          }
        } catch (_) {
          /* fall through */
        }
      }
      // jiosaavn tab: don't fall back to lrclib — the synced tab covers that.
      if (source === "jiosaavn") return notFound();
    }

    // Resolve missing metadata (for lrclib) from the local songs table.
    if ((!artist || !title) && raw) {
      try {
        const row = songMetaStmt.get(raw, saavnId);
        if (row) {
          title = title || row.title || "";
          artist = artist || row.artist || "";
          album = album || row.album || "";
          if (!duration && row.duration_ms) {
            duration = Math.round(row.duration_ms / 1000);
          }
        }
      } catch (_) {
        /* table miss is fine */
      }
    }

    // Last resort for metadata: pull straight from JioSaavn by id.
    if ((!artist || !title) && saavnId) {
      try {
        const song = await getSongById(saavnId);
        if (song) {
          title = title || song.title || "";
          artist = artist || song.artist || "";
          album = album || song.album || "";
          if (!duration && song.durationMs) {
            duration = Math.round(song.durationMs / 1000);
          }
        }
      } catch (_) {
        /* best effort */
      }
    }

    // --- lrclib (synced + plain) ---------------------------------------------
    // Used for source=lrclib and the legacy "both" fallback. Slow, so bounded
    // to fit inside the app's ~20s budget.
    const lrc = await fetchLyrics({ artist, title, album, duration });
    if (lrc && (lrc.plain || (lrc.synced && lrc.synced.length))) {
      const payload = {
        plain: lrc.plain,
        snippet: lrc.snippet,
        synced: lrc.synced,
      };
      cacheLyrics(cacheKey, payload);
      return res.json(payload);
    }

    return notFound();
  } catch (err) {
    console.error("[api/lyrics]", err.message);
    res.status(500).json({ error: err.message });
  }
});

/**
 * Account-level recently played (universal across devices / web).
 *   GET  /api/history          -> [ Track ]  (most recent first)
 *   POST /api/history { track } -> { ok, history }
 * Both require a valid Bearer token (history is per-account).
 */
router.get("/history", requireAuth, (req, res) => {
  res.json(getHistory(req.user.id));
});

router.post("/history", requireAuth, (req, res) => {
  const track = req.body;
  if (!track || !track.id) {
    return res.status(400).json({ error: "track with an id is required" });
  }
  const history = addHistory(req.user.id, track);
  res.json({ ok: true, history });
});

/** GET /api/podcasts/search?q= -> [ Podcast ] */
router.get("/podcasts/search", async (req, res) => {
  try {
    const q = (req.query.q || "").toString().trim();
    res.json(await searchPodcastsUnified(q));
  } catch (err) {
    console.error("[api/podcasts/search]", err.message);
    res.json([]);
  }
});

/** GET /api/podcasts/:id -> Podcast with episodes */
router.get("/podcasts/:id", async (req, res) => {
  try {
    const podcast = await getPodcastUnified(req.params.id);
    if (!podcast) return res.status(404).json({ error: "Podcast not found" });
    res.json(podcast);
  } catch (err) {
    console.error("[api/podcasts/:id]", err.message);
    res.status(500).json({ error: err.message });
  }
});

export default router;
