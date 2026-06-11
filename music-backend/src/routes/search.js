import express from "express";
import { unifiedSearch } from "../services/searchAggregator.js";
import { searchPodcastsUnified } from "../services/podcastService.js";

const router = express.Router();

/**
 * GET /search?q=...&type=
 *   -> { artists, albums, tracks, podcasts }   (shape the Flutter app expects)
 *
 * Backed by the unified JioSaavn -> MusicBrainz aggregator. Songs carry direct
 * stream URLs, so search results are instantly playable.
 */
router.get("/", async (req, res) => {
  try {
    const q = (req.query.q || "").toString().trim();
    const type = (req.query.type || "").toString().toLowerCase();

    if (!q) {
      return res.json({ artists: [], albums: [], tracks: [], podcasts: [] });
    }

    if (type === "podcast") {
      // Unified: local RSS catalog + JioSaavn shows, with a YouTube fallback —
      // so searching any podcast (not just the RSS catalog) returns results.
      const podcasts = await searchPodcastsUnified(q).catch(() => []);
      return res.json({ artists: [], albums: [], tracks: [], podcasts });
    }

    const r = await unifiedSearch(q);
    res.json({
      artists: r.artists,
      albums: r.albums,
      tracks: r.songs, // Track.fromJson reads title/artist/image/streamUrl
      playlists: r.playlists,
      podcasts: r.podcasts,
    });
  } catch (err) {
    console.error("[search]", err.message);
    res.status(500).json({ error: err.message });
  }
});

export default router;
