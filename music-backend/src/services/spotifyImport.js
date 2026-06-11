import axios from "axios";

/**
 * Spotify playlist import.
 *
 * PRIMARY path needs NO credentials: it reads Spotify's public embed page
 * (open.spotify.com/embed/playlist/ID), whose __NEXT_DATA__ JSON carries the
 * full tracklist (title, artist, duration). This is used because Spotify's Web
 * API now returns 403 ("Active premium subscription required for the owner of
 * the app") for client-credentials access to playlist endpoints.
 *
 * OPTIONAL fallback uses the Web API (Client Credentials flow) IF both
 * SPOTIFY_CLIENT_ID and SPOTIFY_CLIENT_SECRET are set in .env — get them from
 * https://developer.spotify.com/dashboard -> "Create app" (no user login). Note
 * this only works while Spotify allows it for your app; the embed path is the
 * reliable default.
 */

const TOKEN_URL = "https://accounts.spotify.com/api/token";
const API = "https://api.spotify.com/v1";
const EMBED = "https://open.spotify.com/embed/playlist";

const UA =
  "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120 Safari/537.36";

// Cached app token { value, expiresAt }.
let tokenCache = null;

/** Extract a Spotify playlist id from a URL, URI, or bare id. */
export function extractPlaylistId(input) {
  const s = String(input || "").trim();
  if (!s) return null;
  const uri = s.match(/playlist:([a-zA-Z0-9]+)/);
  if (uri) return uri[1];
  const url = s.match(/playlist\/([a-zA-Z0-9]+)/);
  if (url) return url[1];
  if (/^[a-zA-Z0-9]+$/.test(s)) return s;
  return null;
}

// ---------------------------------------------------------------------------
// Primary: public embed page scrape (no auth)
// ---------------------------------------------------------------------------

function parseDuration(item) {
  const ms = item?.duration ?? item?.duration_ms ?? 0;
  return Number.isFinite(ms) ? Math.round(ms / 1000) : 0;
}

async function importViaEmbed(id) {
  const res = await axios.get(`${EMBED}/${id}`, {
    headers: { "User-Agent": UA, Accept: "text/html" },
    timeout: 15000,
  });
  const html = String(res.data || "");
  const m = html.match(
    /<script id="__NEXT_DATA__" type="application\/json">([\s\S]*?)<\/script>/
  );
  if (!m) throw new Error("Could not read Spotify playlist (embed format changed)");

  let entity;
  try {
    entity = JSON.parse(m[1])?.props?.pageProps?.state?.data?.entity;
  } catch {
    throw new Error("Could not parse Spotify playlist data");
  }
  if (!entity) throw new Error("Spotify playlist not found or is private");

  const list = entity.trackList || [];
  const tracks = list
    .map((t) => {
      const title = (t.title || "").trim();
      if (!title) return null;
      return {
        title,
        artist: (t.subtitle || "").trim(),
        album: "",
        duration: parseDuration(t),
      };
    })
    .filter(Boolean);

  return {
    name: entity.name || entity.title || "Spotify Playlist",
    description: entity.description || entity.subtitle || "",
    tracks,
  };
}

// ---------------------------------------------------------------------------
// Optional fallback: Web API (client credentials)
// ---------------------------------------------------------------------------

function hasApiCreds() {
  return Boolean(
    process.env.SPOTIFY_CLIENT_ID && process.env.SPOTIFY_CLIENT_SECRET
  );
}

async function getToken() {
  if (tokenCache && Date.now() < tokenCache.expiresAt) return tokenCache.value;
  const id = process.env.SPOTIFY_CLIENT_ID;
  const secret = process.env.SPOTIFY_CLIENT_SECRET;
  const basic = Buffer.from(`${id}:${secret}`).toString("base64");
  const res = await axios.post(TOKEN_URL, "grant_type=client_credentials", {
    headers: {
      Authorization: `Basic ${basic}`,
      "Content-Type": "application/x-www-form-urlencoded",
    },
    timeout: 10000,
  });
  const { access_token, expires_in } = res.data;
  tokenCache = {
    value: access_token,
    expiresAt: Date.now() + (expires_in - 60) * 1000,
  };
  return access_token;
}

function mapApiTrack(item) {
  const t = item?.track || item;
  if (!t || t.is_local) return null;
  const title = t.name;
  if (!title) return null;
  return {
    title,
    artist: (t.artists || []).map((a) => a.name).filter(Boolean).join(", "),
    album: t.album?.name || "",
    duration: t.duration_ms ? Math.round(t.duration_ms / 1000) : 0,
  };
}

async function importViaApi(id) {
  const token = await getToken();
  const auth = { headers: { Authorization: `Bearer ${token}` }, timeout: 15000 };
  const meta = await axios.get(
    `${API}/playlists/${id}?fields=name,description`,
    auth
  );
  const tracks = [];
  let next = `${API}/playlists/${id}/tracks?limit=100&fields=items(track(name,duration_ms,is_local,artists(name),album(name))),next`;
  while (next) {
    const page = await axios.get(next, auth);
    for (const item of page.data.items || []) {
      const mapped = mapApiTrack(item);
      if (mapped) tracks.push(mapped);
    }
    next = page.data.next;
  }
  return {
    name: meta.data.name || "Spotify Playlist",
    description: meta.data.description || "",
    tracks,
  };
}

/**
 * Fetch a public Spotify playlist as { name, description, tracks }.
 * Tries the no-auth embed scrape first; falls back to the Web API (if creds are
 * configured) only when the embed path fails.
 */
export async function importSpotifyPlaylist(url) {
  const id = extractPlaylistId(url);
  if (!id) throw new Error("Could not parse a Spotify playlist id from the URL");

  try {
    const result = await importViaEmbed(id);
    if (result.tracks.length) return result;
    // Empty tracklist — try the API if we can before giving up.
    if (hasApiCreds()) return await importViaApi(id);
    return result;
  } catch (embedErr) {
    if (hasApiCreds()) {
      try {
        return await importViaApi(id);
      } catch (apiErr) {
        throw new Error(
          `Spotify import failed (embed: ${embedErr.message}; api: ${apiErr.message})`
        );
      }
    }
    throw new Error(`Spotify import failed: ${embedErr.message}`);
  }
}

export default { importSpotifyPlaylist, extractPlaylistId };
