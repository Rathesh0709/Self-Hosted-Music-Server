import { performance } from "node:perf_hooks";
import { searchSongs, getSongById } from "./jiosaavn.js";
import { resolveAudio } from "./youtube.js";
import {
  getCachedAudio,
  saveSong,
  recordPlay,
  cacheAudioInBackground,
} from "./cache.js";

/**
 * Playback resolver — the cache -> JioSaavn -> yt-dlp pipeline.
 *
 * Returns the first working stream, tagged with its source, plus the latency.
 * Logs the chosen source and records play history. Shared by /play (redirect)
 * and /api/play (JSON).
 */

function log(source, ms, what) {
  console.log(`[${source}] ${what} (${Math.round(ms)}ms)`);
}

/**
 * @param {{id?:string, artist?:string, title?:string}} q
 * @returns {Promise<{streamUrl:string, source:'cache'|'jiosaavn'|'youtube', latencyMs:number, cacheFile?:string}|null>}
 */
export async function resolvePlayback({ id, artist, title }) {
  const t0 = performance.now();
  const label = `${title || ""} - ${artist || ""}`.trim();

  // STEP 1 — local audio cache (highest priority).
  if (artist && title) {
    const cached = getCachedAudio(artist, title);
    if (cached) {
      const latencyMs = performance.now() - t0;
      log("CACHE", latencyMs, label);
      recordPlay({ songId: id, title, artist, source: "cache", latencyMs });
      return { streamUrl: null, cacheFile: cached.file_path, source: "cache", latencyMs };
    }
  }

  // STEP 2 — JioSaavn (direct CDN URL).
  try {
    let song = null;
    if (id && id.startsWith("jiosaavn:")) {
      song = await getSongById(id.slice("jiosaavn:".length));
    }
    if (!song || !song.streamUrl) {
      const query = [title, artist].filter(Boolean).join(" ") || label;
      const results = await searchSongs(query, { limit: 3 });
      song = results.find((s) => s.streamUrl) || null;
    }
    if (song && song.streamUrl) {
      saveSong(song);
      // Cache the audio for instant future plays (fire-and-forget).
      cacheAudioInBackground(song.artist, song.title, song.streamUrl, "jiosaavn");
      const latencyMs = performance.now() - t0;
      log("JIOSAAVN", latencyMs, song.title);
      recordPlay({
        songId: song.id,
        title: song.title,
        artist: song.artist,
        source: "jiosaavn",
        latencyMs,
      });
      return { streamUrl: song.streamUrl, source: "jiosaavn", latencyMs };
    }
  } catch (err) {
    console.error("[JIOSAAVN] resolve error:", err.message);
  }

  // STEP 3 — yt-dlp (YouTube bestaudio).
  try {
    const query = `${title || ""} ${artist || ""} audio`.trim();
    const yt = await resolveAudio(query);
    if (yt && yt.url) {
      const latencyMs = performance.now() - t0;
      log("YOUTUBE", latencyMs, yt.title);
      recordPlay({ songId: id, title, artist, source: "youtube", latencyMs });
      return { streamUrl: yt.url, source: "youtube", latencyMs };
    }
  } catch (err) {
    console.error("[YOUTUBE] resolve error:", err.message);
  }

  // STEP 4 — nothing found.
  return null;
}

export default { resolvePlayback };
