import {
  getPodcasts as rssAll,
  getPodcast as rssGet,
  searchPodcasts as rssSearch,
} from "./podcasts.js";
import { searchVideos } from "./youtube.js";
import {
  searchShows as jioSearchShows,
  getShow as jioGetShow,
} from "./jiosaavnPodcasts.js";

/**
 * Unified podcast source: local RSS catalog + JioSaavn shows, YouTube fallback.
 *
 * JioSaavn's show API is unofficial, so it's merged in best-effort and degrades
 * to the dependable RSS feeds (and a YouTube search fallback) on failure.
 */

export async function searchPodcastsUnified(query) {
  const q = String(query || "").trim();
  if (!q) return [];

  const [local, jio] = await Promise.all([
    rssSearch(q).catch(() => []),
    jioSearchShows(q).catch(() => []),
  ]);

  const merged = [...local, ...jio];
  if (merged.length) {
    // De-dupe by id, RSS first.
    const seen = new Set();
    return merged.filter((p) => {
      if (!p || seen.has(p.id)) return false;
      seen.add(p.id);
      return true;
    });
  }

  // Fallback: surface YouTube results as lightweight podcast shows.
  const vids = await searchVideos(`${q} podcast`, 12).catch(() => []);
  return vids.map((v) => ({
    id: v.id, // "youtube:<videoId>"
    title: v.title,
    author: "YouTube",
    publisher: "YouTube",
    image: v.image,
    description: "",
    source: "youtube",
    episodeCount: 1,
    episodes: [
      {
        id: v.id,
        title: v.title,
        description: "",
        image: v.image,
        durationMs: (v.duration || 0) * 1000,
        // Resolved on demand via /api/play (yt-dlp), using the title.
        streamUrl: null,
      },
    ],
  }));
}

export async function getPodcastUnified(id) {
  // JioSaavn shows carry the token after the "jiosaavn:" prefix.
  if (typeof id === "string" && id.startsWith("jiosaavn:")) {
    const jio = await jioGetShow(id.slice("jiosaavn:".length)).catch(() => null);
    if (jio) return jio;
  }
  const local = await rssGet(id).catch(() => null);
  if (local) return local;
  return null;
}

export { rssAll };
export default { searchPodcastsUnified, getPodcastUnified };
