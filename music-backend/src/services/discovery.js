import * as jiosaavn from "./jiosaavn.js";
import {
  getCached,
  hasCached,
  setCached,
  persistDiscoveryCache,
} from "./discoveryCache.js";

/**
 * Home-screen discovery feeds, powered by JioSaavn trending/charts so the home
 * reflects current Indian/Tamil music (and every track is instantly playable).
 *
 * Feeds are served from a disk-backed cache; warmDiscovery() refreshes them in
 * the background. JioSaavn is fast (~300ms/call) so warming is quick.
 */

// Languages blended into the home feeds (user's preference first).
const LANGUAGES = ["tamil", "hindi", "english"];

async function gatherFrom(fn) {
  const results = await Promise.all(
    LANGUAGES.map((lang) => fn(lang).catch(() => []))
  );
  return results.flat();
}

function dedupeById(items) {
  const seen = new Set();
  return items.filter((x) => {
    if (!x || seen.has(x.id)) return false;
    seen.add(x.id);
    return true;
  });
}

async function computePopularAlbums() {
  const albums = dedupeById(await gatherFrom(jiosaavn.getTrendingAlbums));
  return albums.slice(0, 24);
}

async function computeNewReleases() {
  // JioSaavn trending albums sorted newest-first.
  const albums = dedupeById(await gatherFrom(jiosaavn.getTrendingAlbums));
  return [...albums].sort((a, b) => (b.year || 0) - (a.year || 0)).slice(0, 24);
}

async function computeTrendingArtists() {
  return dedupeById(await gatherFrom(jiosaavn.getTrendingArtists)).slice(0, 24);
}

async function computeRecommendedTracks() {
  const songs = dedupeById(await gatherFrom(jiosaavn.getTrendingSongs));
  return songs.filter((s) => s.streamUrl).slice(0, 30);
}

async function computeLanguageSongs(language) {
  const songs = dedupeById(
    await jiosaavn.getTrendingSongs(language).catch(() => [])
  );
  return songs.filter((s) => s.streamUrl).slice(0, 24);
}

const computeHindiSongs = () => computeLanguageSongs("hindi");
const computeEnglishSongs = () => computeLanguageSongs("english");

async function computeFeaturedPlaylists() {
  return dedupeById(await gatherFrom(jiosaavn.getFeaturedPlaylists)).slice(0, 20);
}

const FEEDS = {
  popularAlbums: computePopularAlbums,
  newReleases: computeNewReleases,
  trendingArtists: computeTrendingArtists,
  recommended: computeRecommendedTracks,
  hindiSongs: computeHindiSongs,
  englishSongs: computeEnglishSongs,
  featuredPlaylists: computeFeaturedPlaylists,
};

// --------------------------------------------------------------------------
// Public API: cache-first. Returns cached value instantly; computes on a cold
// cache (slow, one-time) and stores the result.
// --------------------------------------------------------------------------

async function cacheFirst(key) {
  // Treat a present-but-empty cached feed as a miss and recompute, so a feed
  // that was warmed while JioSaavn was briefly unreachable (or persisted empty)
  // self-heals on the next request instead of serving a blank home screen.
  if (hasCached(key)) {
    const cached = getCached(key);
    if (Array.isArray(cached) && cached.length > 0) return cached;
  }
  try {
    const value = await FEEDS[key]();
    if (Array.isArray(value) && value.length > 0) setCached(key, value);
    return value;
  } catch (_) {
    return getCached(key) || [];
  }
}

export const popularAlbums = () => cacheFirst("popularAlbums");
export const newReleases = () => cacheFirst("newReleases");
export const trendingArtists = () => cacheFirst("trendingArtists");
export const recommendedTracks = () => cacheFirst("recommended");
export const hindiSongs = () => cacheFirst("hindiSongs");
export const englishSongs = () => cacheFirst("englishSongs");
export const featuredPlaylists = () => cacheFirst("featuredPlaylists");

export function trendingSearches() {
  return [
    "Oorum Blood",
    "Dude",
    "Anirudh",
    "Arijit Singh",
    "Sai Abhyankkar",
    "Tamil hits",
    "Coldplay",
  ];
}

/** Recompute every feed and persist to disk. Safe to run in the background. */
export async function warmDiscovery() {
  for (const key of Object.keys(FEEDS)) {
    try {
      setCached(key, await FEEDS[key]());
    } catch (err) {
      console.error(`[discovery] warm ${key} failed:`, err.message);
    }
  }
  persistDiscoveryCache();
  console.log("[discovery] warm complete");
}
