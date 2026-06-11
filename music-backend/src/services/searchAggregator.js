import * as jiosaavn from "./jiosaavn.js";
import {
  searchArtists as mbArtists,
  searchAlbums as mbAlbums,
  searchTracks as mbTracks,
} from "./library.js";
import { searchPodcasts as localPodcastSearch } from "./podcasts.js";
import { searchShows as jioSearchShows } from "./jiosaavnPodcasts.js";
import { saveSong } from "./cache.js";

/**
 * Unified search: JioSaavn (primary) -> MusicBrainz (fallback), deduplicated.
 *
 *   songs come from JioSaavn search.getResults (which include direct stream
 *   URLs, so results are instantly playable); albums/artists/playlists come
 *   from JioSaavn autocomplete. MusicBrainz fills in only when JioSaavn is dry.
 */

function norm(s) {
  return String(s || "").toLowerCase().replace(/\s+/g, " ").trim();
}

function artistKey(s) {
  return norm(s)
    .split(",")
    .map((x) => x.trim())
    .filter(Boolean)
    .sort()
    .join("|");
}

function dedupe(items, keyFn) {
  const seen = new Set();
  const out = [];
  for (const item of items) {
    const k = keyFn(item);
    if (k && seen.has(k)) continue;
    if (k) seen.add(k);
    out.push(item);
  }
  return out;
}

/**
 * Dedupe keeping the "best" item per key (highest score). Used for songs so the
 * canonical / most-played version (real album) wins over playlist-tagged copies.
 */
function dedupeBest(items, keyFn, scoreFn) {
  const best = new Map();
  const order = [];
  for (const item of items) {
    const k = keyFn(item);
    if (!k) {
      order.push(item);
      continue;
    }
    const existing = best.get(k);
    if (!existing) {
      best.set(k, item);
      order.push(k);
    } else if (scoreFn(item) > scoreFn(existing)) {
      best.set(k, item);
    }
  }
  return order.map((o) => (typeof o === "string" ? best.get(o) : o));
}

export async function unifiedSearch(query) {
  const q = String(query || "").trim();
  if (!q) {
    return { songs: [], albums: [], artists: [], playlists: [], podcasts: [] };
  }

  const [songsRes, autoRes, artistsRes, podcastsRes, jioShowsRes] =
    await Promise.all([
      jiosaavn.searchSongs(q, { limit: 25 }).catch(() => []),
      jiosaavn.search(q).catch(() => null),
      jiosaavn.searchArtists(q).catch(() => []),
      localPodcastSearch(q).catch(() => []),
      jioSearchShows(q).catch(() => []),
    ]);

  let songs = songsRes || [];
  let albums = autoRes?.albums || [];
  // Prefer artists derived from the song results (real, tappable) and fall back
  // to the cleaned autocomplete artists.
  let artists = (artistsRes?.length ? artistsRes : autoRes?.artists) || [];
  let playlists = autoRes?.playlists || [];

  // MusicBrainz fallback ONLY when JioSaavn is completely dry (no songs). For an
  // Indian/Tamil song search we never want Western MusicBrainz noise.
  if (!songs.length) {
    const [a, al, t] = await Promise.all([
      mbArtists(q).catch(() => []),
      mbAlbums(q).catch(() => []),
      mbTracks(q).catch(() => []),
    ]);
    artists = a;
    albums = al;
    songs = t;
  }

  // Deduplicate. For songs keep the most-played (canonical) version so a real
  // album wins over playlist/compilation-tagged duplicates.
  songs = dedupeBest(
    songs,
    (s) => `${norm(s.title)}|${artistKey(s.artist)}`,
    (s) => s.playCount || 0
  );
  albums = dedupe(albums, (a) => `${norm(a.title)}|${artistKey(a.artist)}`);
  artists = dedupe(artists, (a) => norm(a.name));
  playlists = dedupe(playlists, (p) => norm(p.title));

  // Persist songs so /api/play + history can resolve them instantly later.
  for (const s of songs) {
    if (s.streamUrl) saveSong(s);
  }

  // Merge RSS + JioSaavn podcast results (RSS first), de-duped by id.
  const podcastSeen = new Set();
  const podcasts = [...(podcastsRes || []), ...(jioShowsRes || [])].filter(
    (p) => {
      if (!p || podcastSeen.has(p.id)) return false;
      podcastSeen.add(p.id);
      return true;
    }
  );

  return { songs, albums, artists, playlists, podcasts };
}

export default { unifiedSearch };
