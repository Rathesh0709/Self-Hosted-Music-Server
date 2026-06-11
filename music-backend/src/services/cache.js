import path from "path";
import fs from "fs";
import axios from "axios";
import { fileURLToPath } from "url";
import { db } from "../db/database.js";

/**
 * CacheService — metadata + audio + artwork cache backed by SQLite + disk.
 *
 *   cache key = normalized "artist|title" (for audio) or entity id (artwork).
 *
 * Highest-priority audio source: a fully-downloaded local file. Metadata rows
 * make repeat searches/plays instant and feed play history.
 */

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const CACHE_ROOT = path.resolve(__dirname, "../../cache");
export const AUDIO_DIR = path.join(CACHE_ROOT, "audio");
export const ARTWORK_DIR = path.join(CACHE_ROOT, "artwork");

for (const dir of [AUDIO_DIR, ARTWORK_DIR]) {
  if (!fs.existsSync(dir)) fs.mkdirSync(dir, { recursive: true });
}

export function cacheKey(artist, title) {
  return `${String(artist || "").toLowerCase().trim()}|${String(title || "")
    .toLowerCase()
    .trim()}`;
}

// ---------------------------------------------------------------------------
// Songs / metadata
// ---------------------------------------------------------------------------

const upsertSong = db.prepare(`
  INSERT INTO songs (id, saavn_id, source, title, artist, album, album_id,
                     image, duration_ms, stream_url, has_lyrics, created_at)
  VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
  ON CONFLICT(id) DO UPDATE SET
    stream_url = excluded.stream_url,
    image = excluded.image,
    duration_ms = excluded.duration_ms
`);

export function saveSong(song) {
  try {
    upsertSong.run(
      song.id,
      song.saavnId || null,
      song.source || null,
      song.title,
      song.artist || null,
      song.album || null,
      song.albumId || null,
      song.image || null,
      song.durationMs || 0,
      song.streamUrl || null,
      song.hasLyrics ? 1 : 0,
      Date.now()
    );
  } catch (err) {
    console.error("[cache] saveSong:", err.message);
  }
}

const getSongStmt = db.prepare("SELECT * FROM songs WHERE id = ?");
export function getSong(id) {
  return getSongStmt.get(id) || null;
}

// ---------------------------------------------------------------------------
// Audio file cache
// ---------------------------------------------------------------------------

const getEntry = db.prepare("SELECT * FROM cache_entries WHERE key = ? AND type = ?");
const upsertEntry = db.prepare(`
  INSERT INTO cache_entries (key, type, file_path, url, source, size, created_at, accessed_at)
  VALUES (?, ?, ?, ?, ?, ?, ?, ?)
  ON CONFLICT(key) DO UPDATE SET
    file_path = excluded.file_path, url = excluded.url,
    source = excluded.source, size = excluded.size, accessed_at = excluded.accessed_at
`);
const touchEntry = db.prepare("UPDATE cache_entries SET accessed_at = ? WHERE key = ?");

/** Returns a cached audio file path if it exists on disk, else null. */
export function getCachedAudio(artist, title) {
  const key = cacheKey(artist, title);
  const row = getEntry.get(key, "audio");
  if (row && row.file_path && fs.existsSync(row.file_path)) {
    touchEntry.run(Date.now(), key);
    return row;
  }
  return null;
}

export function recordCachedAudio(artist, title, filePath, source, url) {
  const key = cacheKey(artist, title);
  let size = 0;
  try {
    size = fs.statSync(filePath).size;
  } catch {
    /* ignore */
  }
  upsertEntry.run(key, "audio", filePath, url || null, source || null, size, Date.now(), Date.now());
}

export function audioFilePath(artist, title) {
  const safe = cacheKey(artist, title).replace(/[^a-z0-9]+/g, "_").slice(0, 120);
  return path.join(AUDIO_DIR, `${safe}.m4a`);
}

// Tracks in-flight downloads so we don't fetch the same song twice.
const downloading = new Set();

/**
 * Fire-and-forget: download `url` to the audio cache for future instant plays.
 * Safe to call on every play — it no-ops if already cached or in flight.
 */
export function cacheAudioInBackground(artist, title, url, source) {
  if (!artist || !title || !url) return;
  const key = cacheKey(artist, title);
  if (downloading.has(key)) return;
  if (getEntry.get(key, "audio")) return; // already recorded
  const filePath = audioFilePath(artist, title);
  if (fs.existsSync(filePath)) {
    recordCachedAudio(artist, title, filePath, source, url);
    return;
  }
  downloading.add(key);
  axios
    .get(url, { responseType: "stream", timeout: 20000 })
    .then(
      (res) =>
        new Promise((resolve, reject) => {
          const out = fs.createWriteStream(filePath);
          res.data.pipe(out);
          out.on("finish", resolve);
          out.on("error", reject);
          res.data.on("error", reject);
        })
    )
    .then(() => {
      recordCachedAudio(artist, title, filePath, source, url);
      console.log(`[CACHE] saved ${title} - ${artist}`);
    })
    .catch((err) => {
      try {
        if (fs.existsSync(filePath)) fs.unlinkSync(filePath);
      } catch {
        /* ignore */
      }
      console.error("[cache] download failed:", err.message);
    })
    .finally(() => downloading.delete(key));
}

// ---------------------------------------------------------------------------
// Play history
// ---------------------------------------------------------------------------

const insertHistory = db.prepare(`
  INSERT INTO play_history (song_id, title, artist, source, latency_ms, played_at)
  VALUES (?, ?, ?, ?, ?, ?)
`);

export function recordPlay({ songId, title, artist, source, latencyMs }) {
  try {
    insertHistory.run(songId || null, title || null, artist || null, source || null, latencyMs || 0, Date.now());
  } catch (err) {
    console.error("[cache] recordPlay:", err.message);
  }
}

const recentHistory = db.prepare(
  "SELECT * FROM play_history ORDER BY played_at DESC LIMIT ?"
);
export function getPlayHistory(limit = 50) {
  return recentHistory.all(limit);
}

export default {
  cacheKey,
  saveSong,
  getSong,
  getCachedAudio,
  recordCachedAudio,
  cacheAudioInBackground,
  audioFilePath,
  recordPlay,
  getPlayHistory,
  AUDIO_DIR,
  ARTWORK_DIR,
};
