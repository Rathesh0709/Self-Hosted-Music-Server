import axios from "axios";
import CryptoJS from "crypto-js";

/**
 * JioSaavn service — primary metadata + audio + lyrics + podcast source.
 *
 * Talks to JioSaavn's public (unofficial) API directly, so no external service
 * needs to run. Song media URLs come back DES-encrypted; we decrypt them into
 * direct, range-streamable CDN URLs (no torrents, instant playback).
 *
 * This is the keystone that gives sub-3s playback and full Indian/Tamil catalog.
 */

const API = "https://www.jiosaavn.com/api.php";

// Shared params JioSaavn's web client sends.
const BASE_PARAMS = {
  _format: "json",
  _marker: "0",
  api_version: "4",
  ctx: "web6dot0",
};

const http = axios.create({
  baseURL: API,
  timeout: 10000,
  headers: {
    "User-Agent":
      "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120 Safari/537.36",
    Accept: "application/json, text/plain, */*",
  },
});

// JioSaavn responses sometimes arrive as a JSON string with a leading garbage
// line; this parses defensively.
function parseBody(data) {
  if (typeof data === "object") return data;
  try {
    return JSON.parse(data);
  } catch {
    // Strip everything before the first '{'.
    const i = String(data).indexOf("{");
    if (i >= 0) {
      try {
        return JSON.parse(String(data).slice(i));
      } catch {
        /* fall through */
      }
    }
    return null;
  }
}

async function call(params) {
  const res = await http.get("", {
    params: { ...BASE_PARAMS, ...params },
    transformResponse: [(d) => d], // keep raw; we parse ourselves
  });
  return parseBody(res.data);
}

// ---------------------------------------------------------------------------
// Media URL decryption
// ---------------------------------------------------------------------------

// JioSaavn DES-ECB key (public/well-known). Decryption uses crypto-js because
// Node's OpenSSL 3 disables the legacy DES-ECB cipher. The decrypted URL ends
// in "_96.mp4"; we swap the bitrate for the requested quality.
const DES_KEY = CryptoJS.enc.Utf8.parse("38346591");

const QUALITY_MAP = {
  "12kbps": "_12.mp4",
  "48kbps": "_48.mp4",
  "96kbps": "_96.mp4",
  "160kbps": "_160.mp4",
  "320kbps": "_320.mp4",
};

/** Decrypt encrypted_media_url -> { quality, url }[] (highest last). */
export function decryptDownloadUrls(encryptedUrl) {
  if (!encryptedUrl) return [];
  try {
    const decrypted = CryptoJS.DES.decrypt(
      { ciphertext: CryptoJS.enc.Base64.parse(encryptedUrl) },
      DES_KEY,
      { mode: CryptoJS.mode.ECB, padding: CryptoJS.pad.Pkcs7 }
    ).toString(CryptoJS.enc.Utf8);
    if (!decrypted) return [];
    // decrypted e.g. https://aac.saavncdn.com/.../id_96.mp4
    return Object.entries(QUALITY_MAP).map(([quality, suffix]) => ({
      quality,
      url: decrypted.replace(/_\d+\.mp4$/, suffix),
    }));
  } catch {
    return [];
  }
}

/** Highest-bitrate direct stream URL for a raw JioSaavn song object. */
export function bestStreamUrl(rawSong) {
  const enc =
    rawSong?.more_info?.encrypted_media_url ||
    rawSong?.encrypted_media_url ||
    null;
  const urls = decryptDownloadUrls(enc);
  return urls.length ? urls[urls.length - 1].url : null;
}

// ---------------------------------------------------------------------------
// Normalizers -> Flutter-app shapes (see lib/models/*.dart)
// ---------------------------------------------------------------------------

function decodeEntities(s) {
  return String(s || "")
    .replace(/&quot;/g, '"')
    .replace(/&amp;/g, "&")
    .replace(/&#039;/g, "'")
    .replace(/&apos;/g, "'")
    .replace(/&gt;/g, ">")
    .replace(/&lt;/g, "<");
}

function norm(s) {
  return String(s || "").toLowerCase().replace(/\s+/g, " ").trim();
}

/** Upgrade a JioSaavn image URL to the largest size and force https. */
function upscaleImage(url) {
  return String(url || "")
    .replace(/^http:\/\//i, "https://")
    .replace(/\d+x\d+/g, "500x500");
}

/** Pick the largest image from JioSaavn's image string/array. */
function imageOf(raw) {
  const img = raw?.image || raw?.more_info?.image;
  if (typeof img === "string") return upscaleImage(img);
  if (Array.isArray(img) && img.length) {
    const last = img[img.length - 1];
    return upscaleImage((last?.link || last?.url || "").toString());
  }
  return "";
}

function artistsOf(raw) {
  const am = raw?.more_info?.artistMap || raw?.artistMap;
  // Prefer the first non-empty list (empty arrays are truthy, so check length).
  const map =
    (am?.primary_artists?.length && am.primary_artists) ||
    (am?.artists?.length && am.artists) ||
    (am?.featured_artists?.length && am.featured_artists) ||
    null;
  if (Array.isArray(map) && map.length) {
    return map
      .map((a) => decodeEntities(a.name))
      .filter(Boolean)
      .slice(0, 3)
      .join(", ");
  }
  if (raw?.subtitle) return decodeEntities(raw.subtitle);
  if (raw?.more_info?.music) return decodeEntities(raw.more_info.music);
  return "Unknown Artist";
}

/** Raw JioSaavn song -> Track shape (carries a direct streamUrl). */
export function mapSong(raw) {
  const durSec = parseInt(raw?.more_info?.duration ?? raw?.duration ?? 0, 10);
  return {
    id: `jiosaavn:${raw.id || raw.perma_url || raw.title}`,
    saavnId: raw.id,
    source: "jiosaavn",
    title: decodeEntities(raw.title || raw.song),
    artist: artistsOf(raw),
    album: decodeEntities(raw?.more_info?.album || raw?.album || ""),
    albumId: raw?.more_info?.album_id
      ? `jiosaavn:${raw.more_info.album_id}`
      : "",
    image: imageOf(raw),
    durationMs: (Number.isFinite(durSec) ? durSec : 0) * 1000,
    streamUrl: bestStreamUrl(raw),
    hasLyrics: raw?.more_info?.has_lyrics === "true",
    playCount: parseInt(raw.play_count ?? raw?.more_info?.play_count ?? 0, 10) || 0,
  };
}

export function mapAlbum(raw) {
  return {
    id: `jiosaavn:${raw.id}`,
    saavnId: raw.id,
    source: "jiosaavn",
    title: decodeEntities(raw.title),
    artist: artistsOf(raw),
    image: imageOf(raw),
    year: parseInt(raw.year, 10) || null,
    type: "album",
  };
}

export function mapArtist(raw) {
  return {
    id: `jiosaavn:${raw.id}`,
    saavnId: raw.id,
    source: "jiosaavn",
    name: decodeEntities(raw.title || raw.name),
    image: imageOf(raw),
  };
}

export function mapPlaylist(raw) {
  return {
    id: `jiosaavn:${raw.id}`,
    saavnId: raw.id,
    source: "jiosaavn",
    title: decodeEntities(raw.title),
    image: imageOf(raw),
    description: decodeEntities(raw.subtitle || ""),
  };
}

// ---------------------------------------------------------------------------
// Public API
// ---------------------------------------------------------------------------

/** Global multi-type search. Returns { songs, albums, artists, playlists }. */
export async function search(query) {
  const data = await call({
    __call: "autocomplete.get",
    query,
    cc: "in",
    includeMetaTags: "1",
  });
  if (!data) return { songs: [], albums: [], artists: [], playlists: [] };

  const songs = (data.songs?.data || []).map(mapSong);
  const albums = (data.albums?.data || []).map(mapAlbum);
  const artists = (data.artists?.data || []).map(mapArtist);

  // JioSaavn autocomplete returns junk "artist" entities (mis-tagged uploads
  // create artist pages named after a song). Drop artists whose name matches the
  // query or any returned song/album title.
  const junk = new Set(
    [query, ...songs.map((s) => s.title), ...albums.map((a) => a.title)].map(
      (s) => norm(s)
    )
  );
  const cleanArtists = artists.filter(
    (a) => a.name && !junk.has(norm(a.name))
  );

  return {
    songs,
    albums,
    artists: cleanArtists,
    playlists: (data.playlists?.data || []).map(mapPlaylist),
  };
}

/** Song search only (richer than autocomplete; has encrypted_media_url). */
export async function searchSongs(query, { page = 1, limit = 20 } = {}) {
  const data = await call({
    __call: "search.getResults",
    q: query,
    n: String(limit),
    p: String(page),
  });
  return (data?.results || []).map(mapSong);
}

/**
 * Real, tappable artists for a query, derived from the song search results'
 * artistMap (ids + images). Far more reliable than autocomplete, which returns
 * junk artist pages named after songs.
 */
export async function searchArtists(query) {
  const data = await call({
    __call: "search.getResults",
    q: query,
    n: "20",
    p: "1",
  });
  const seen = new Map();
  for (const song of data?.results || []) {
    const primary = song?.more_info?.artistMap?.primary_artists || [];
    for (const a of primary) {
      if (!a.id || seen.has(a.id)) continue;
      seen.set(a.id, {
        id: `jiosaavn:${a.id}`,
        saavnId: a.id,
        source: "jiosaavn",
        name: decodeEntities(a.name),
        image: upscaleImage(a.image || ""),
      });
    }
  }
  return [...seen.values()].slice(0, 15);
}

/** Full song details by JioSaavn id (guarantees encrypted_media_url). */
export async function getSongById(id) {
  const data = await call({ __call: "song.getDetails", pids: id });
  const raw = data?.songs?.[0] || data?.[id];
  return raw ? mapSong(raw) : null;
}

/**
 * Related songs for autoplay radio. Tries JioSaavn's recommender (reco.getreco)
 * by song id, then falls back to more songs by the same artist.
 */
export async function getRelated({ id, artist, title } = {}) {
  const saavnId = id && id.startsWith("jiosaavn:") ? id.slice("jiosaavn:".length) : id;
  if (saavnId) {
    try {
      const data = await call({ __call: "reco.getreco", pid: saavnId });
      const list = Array.isArray(data) ? data : data?.data || [];
      const mapped = list.map(mapSong).filter((s) => s.streamUrl);
      if (mapped.length) return mapped;
    } catch {
      /* fall through */
    }
  }
  // Fallback: more from the artist (or the title).
  const query = [artist, title].filter(Boolean).join(" ") || artist || title;
  if (!query) return [];
  const songs = await searchSongs(query, { limit: 15 }).catch(() => []);
  return songs.filter((s) => s.streamUrl);
}

/** Trending songs for a language (default Tamil) -> Track shape with streams. */
export async function getTrendingSongs(language = "tamil") {
  const data = await call({
    __call: "content.getTrending",
    entity_type: "song",
    entity_language: language,
  });
  const list = Array.isArray(data) ? data : data?.data || [];
  return list.map(mapSong);
}

/** Trending albums for a language -> Album shape. */
export async function getTrendingAlbums(language = "tamil") {
  const data = await call({
    __call: "content.getTrending",
    entity_type: "album",
    entity_language: language,
  });
  const list = Array.isArray(data) ? data : data?.data || [];
  return list.map(mapAlbum);
}

/** Distinct artists pulled from trending songs -> Artist shape. */
export async function getTrendingArtists(language = "tamil") {
  const data = await call({
    __call: "content.getTrending",
    entity_type: "song",
    entity_language: language,
  });
  const list = Array.isArray(data) ? data : data?.data || [];
  const seen = new Set();
  const artists = [];
  for (const song of list) {
    const primary = song?.more_info?.artistMap?.primary_artists || [];
    for (const a of primary) {
      if (!a.id || seen.has(a.id)) continue;
      seen.add(a.id);
      artists.push({
        id: `jiosaavn:${a.id}`,
        saavnId: a.id,
        source: "jiosaavn",
        name: decodeEntities(a.name),
        image: upscaleImage(a.image || ""),
      });
    }
  }
  return artists.slice(0, 20);
}

/** Featured/editorial playlists -> Playlist shape. */
export async function getFeaturedPlaylists(language = "tamil") {
  const data = await call({
    __call: "content.getFeaturedPlaylists",
    entity_language: language,
  });
  const list = data?.data || (Array.isArray(data) ? data : []);
  return list.map(mapPlaylist);
}

/** Full album detail by JioSaavn album id -> Album shape with tracks[]. */
export async function getAlbum(albumId) {
  const data = await call({ __call: "content.getAlbumDetails", albumid: albumId });
  if (!data || !data.id) return null;
  const songs = (data.list || []).map(mapSong);
  return {
    id: `jiosaavn:${data.id}`,
    saavnId: data.id,
    source: "jiosaavn",
    title: decodeEntities(data.title),
    artist: artistsOf(data),
    artwork: imageOf(data),
    image: imageOf(data),
    year: parseInt(data.year, 10) || null,
    type: "album",
    trackCount: songs.length,
    tracks: songs,
  };
}

/** Full artist detail by JioSaavn artist id -> Artist shape. */
export async function getArtist(artistId) {
  const data = await call({
    __call: "artist.getArtistPageDetails",
    artistId,
    n_song: "20",
    n_album: "20",
  });
  if (!data || !data.artistId) return null;
  const topSongs = (data.topSongs?.songs || data.topSongs || []).map(mapSong);
  const topAlbums = (data.topAlbums?.albums || data.topAlbums || []).map(mapAlbum);
  const singles = (data.singles?.albums || data.singles || []).map(mapAlbum);
  return {
    id: `jiosaavn:${data.artistId}`,
    saavnId: data.artistId,
    source: "jiosaavn",
    name: decodeEntities(data.name),
    image: imageOf(data),
    bio: decodeEntities(data.subtitle || ""),
    popularTracks: topSongs,
    albums: topAlbums,
    singles,
  };
}

/** Full playlist detail by JioSaavn playlist id -> Playlist shape with tracks[]. */
export async function getPlaylist(listId) {
  const data = await call({ __call: "playlist.getDetails", listid: listId });
  if (!data || !data.id) return null;
  const songs = (data.list || []).map(mapSong);
  return {
    id: `jiosaavn:${data.id}`,
    saavnId: data.id,
    source: "jiosaavn",
    title: decodeEntities(data.title),
    image: imageOf(data),
    description: decodeEntities(data.subtitle || ""),
    trackCount: songs.length,
    tracks: songs,
  };
}

/** Plain-text + (when present) synced lyrics for a JioSaavn song id. */
export async function getLyrics(id) {
  const data = await call({ __call: "lyrics.getLyrics", lyrics_id: id });
  if (!data || !data.lyrics) return null;
  return {
    plain: decodeEntities(data.lyrics).replace(/<br\s*\/?>/g, "\n"),
    snippet: decodeEntities(data.snippet || ""),
    copyright: decodeEntities(data.lyrics_copyright || ""),
    synced: null, // JioSaavn lyrics are plain; synced source layered separately
  };
}

export default {
  search,
  searchSongs,
  getSongById,
  getLyrics,
  bestStreamUrl,
  decryptDownloadUrls,
  mapSong,
};
