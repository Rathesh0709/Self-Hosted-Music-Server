import axios from "axios";

/**
 * lrclib.net lyrics service — time-synced + plain lyrics.
 *
 * lrclib is a free, open lyrics database that returns LRC-format synced lyrics
 * (`[mm:ss.xx]text`). We try the fuzzy /search endpoint first (tolerant of
 * imperfect metadata), then fall back to the exact /get signature lookup.
 *
 * JioSaavn only gives us plain lyrics, so this layers in the synced track that
 * powers the karaoke-style highlight in the app.
 */

const http = axios.create({
  baseURL: "https://lrclib.net/api",
  // lrclib's /search can be slow (5–12s) with large payloads; allow enough time
  // to still land inside the app's ~20s lyrics budget (JioSaavn is tried first).
  timeout: 15000,
  headers: {
    // lrclib asks clients to identify themselves with a descriptive UA.
    "User-Agent":
      "AuraMusic/1.0 (https://github.com/aura-music; music streaming app)",
    Accept: "application/json",
  },
});

/**
 * Parse LRC text ("[mm:ss.xx]line") into [{ time, text }] sorted by time.
 * Supports multiple timestamps on one line and keeps blank lines as spacers.
 */
function parseLrc(lrc) {
  if (!lrc || typeof lrc !== "string") return null;
  const tag = /\[(\d{1,2}):(\d{2})(?:[.:](\d{1,3}))?\]/g;
  const out = [];
  for (const raw of lrc.split(/\r?\n/)) {
    tag.lastIndex = 0;
    const stamps = [];
    let m;
    while ((m = tag.exec(raw)) !== null) {
      const min = parseInt(m[1], 10) || 0;
      const sec = parseInt(m[2], 10) || 0;
      const fracStr = m[3] || "0";
      // Normalize 1-3 digit fraction to a fraction of a second.
      const frac = parseInt(fracStr, 10) / Math.pow(10, fracStr.length);
      stamps.push(min * 60 + sec + frac);
    }
    if (!stamps.length) continue;
    const text = raw.replace(tag, "").trim();
    for (const time of stamps) {
      out.push({ time: Math.round(time * 1000) / 1000, text });
    }
  }
  if (!out.length) return null;
  out.sort((a, b) => a.time - b.time);
  return out;
}

function snippetOf(plain) {
  if (!plain) return "";
  return plain
    .split(/\r?\n/)
    .filter((l) => l.trim())
    .slice(0, 2)
    .join(" ");
}

/** Shape an lrclib record into our { plain, snippet, synced, lrcRaw } result. */
function shape(rec) {
  if (!rec) return null;
  const plain = (rec.plainLyrics || "").trim();
  const lrcRaw = rec.syncedLyrics || "";
  const synced = parseLrc(lrcRaw);
  if (!plain && !synced) return null;
  return {
    plain: plain || (synced ? synced.map((l) => l.text).join("\n") : ""),
    snippet: snippetOf(plain),
    synced,
    lrcRaw,
  };
}

/**
 * Fetch lyrics for a track. Returns { plain, snippet, synced, lrcRaw } or null.
 *
 * @param {{artist?:string,title?:string,album?:string,duration?:number}} meta
 *   duration is in seconds (used to disambiguate the exact /get lookup).
 */
export async function fetchLyrics({ artist, title, album, duration } = {}) {
  const trackName = (title || "").trim();
  const artistName = (artist || "").trim();
  if (!trackName) return null;

  // 1. Fuzzy search — most tolerant of metadata differences.
  try {
    const params = { track_name: trackName };
    if (artistName) params.artist_name = artistName;
    if (album) params.album_name = String(album).trim();
    const { data } = await http.get("/search", { params });
    if (Array.isArray(data) && data.length) {
      // Prefer a result with synced lyrics, then closest duration.
      const ranked = [...data].sort((a, b) => {
        const aSync = a.syncedLyrics ? 1 : 0;
        const bSync = b.syncedLyrics ? 1 : 0;
        if (aSync !== bSync) return bSync - aSync;
        if (duration) {
          const ad = Math.abs((a.duration || 0) - duration);
          const bd = Math.abs((b.duration || 0) - duration);
          return ad - bd;
        }
        return 0;
      });
      const shaped = shape(ranked[0]);
      if (shaped) return shaped;
    }
  } catch {
    /* fall through to /get */
  }

  // 2. Exact signature lookup.
  try {
    const params = { track_name: trackName, artist_name: artistName };
    if (album) params.album_name = String(album).trim();
    if (duration) params.duration = Math.round(duration);
    const { data } = await http.get("/get", { params });
    const shaped = shape(data);
    if (shaped) return shaped;
  } catch {
    /* no match */
  }

  return null;
}

export default { fetchLyrics };
