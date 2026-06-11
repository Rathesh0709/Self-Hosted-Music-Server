import axios from "axios";

import { bestStreamUrl } from "./jiosaavn.js";

/**
 * JioSaavn podcast (a.k.a. "show") source — best-effort.
 *
 * JioSaavn's show API is unofficial and not always stable, so every call is
 * defensively wrapped and degrades to an empty result. Shapes match the RSS
 * podcast objects in podcasts.js (see lib/models/podcast.dart): a Podcast has
 * { id, title, author, image, description, episodes[], episodeCount }.
 */

const API = "https://www.jiosaavn.com/api.php";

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

function parseBody(data) {
  if (typeof data === "object") return data;
  try {
    return JSON.parse(data);
  } catch {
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
    transformResponse: [(d) => d],
  });
  return parseBody(res.data);
}

function decodeEntities(s) {
  return String(s || "")
    .replace(/&quot;/g, '"')
    .replace(/&amp;/g, "&")
    .replace(/&#039;/g, "'")
    .replace(/&apos;/g, "'")
    .replace(/&gt;/g, ">")
    .replace(/&lt;/g, "<");
}

function upscale(url) {
  return String(url || "")
    .replace(/^http:\/\//i, "https://")
    .replace(/\d+x\d+/g, "500x500");
}

function imageOf(raw) {
  const img = raw?.image || raw?.more_info?.image;
  if (typeof img === "string") return upscale(img);
  if (Array.isArray(img) && img.length) {
    const last = img[img.length - 1];
    return upscale((last?.link || last?.url || "").toString());
  }
  return "";
}

/** Extract the show "token" (last perma_url path segment) for detail lookups. */
function tokenOf(raw) {
  const url = raw?.perma_url || raw?.url || "";
  const parts = String(url).split("/").filter(Boolean);
  return parts.length ? parts[parts.length - 1] : "";
}

/** Raw JioSaavn show -> Podcast summary shape. */
function mapShow(raw) {
  const token = tokenOf(raw);
  return {
    // Carry the token so getShow can fetch episodes; fall back to the id.
    id: `jiosaavn:${token || raw.id}`,
    saavnId: raw.id,
    token,
    source: "jiosaavn",
    title: decodeEntities(raw.title || raw.name),
    author: decodeEntities(
      raw?.more_info?.featured_artists ||
        raw?.subtitle ||
        raw?.more_info?.subtitle ||
        ""
    ),
    image: imageOf(raw),
    artwork: imageOf(raw),
    description: decodeEntities(raw?.more_info?.description || raw?.subtitle || ""),
    category: "Podcast",
    episodes: [],
    episodeCount: parseInt(raw?.more_info?.episode_count, 10) || 0,
  };
}

function mapEpisode(raw, podcastId, podcastName, fallbackArt) {
  const durSec = parseInt(raw?.more_info?.duration ?? raw?.duration ?? 0, 10);
  return {
    id: `jiosaavn:${raw.id}`,
    title: decodeEntities(raw.title || raw.song || "Episode"),
    podcastId,
    podcastName,
    description: decodeEntities(raw?.more_info?.description || ""),
    image: imageOf(raw) || fallbackArt,
    streamUrl: bestStreamUrl(raw),
    durationMs: (Number.isFinite(durSec) ? durSec : 0) * 1000,
    publishedAt: raw?.more_info?.release_date || null,
  };
}

/** Shows matching a query (via JioSaavn autocomplete's shows bucket). */
export async function searchShows(query) {
  const q = String(query || "").trim();
  if (!q) return [];
  try {
    const data = await call({
      __call: "autocomplete.get",
      query: q,
      cc: "in",
      includeMetaTags: "1",
    });
    const shows = data?.shows?.data || data?.episodes?.data || [];
    return shows
      .filter((s) => s && s.id)
      .map(mapShow)
      .filter((s) => s.title && s.title !== "Podcast");
  } catch {
    return [];
  }
}

/**
 * Browsable JioSaavn shows for the podcasts home feed, from the official
 * top-shows charts across a few languages (real, named shows — not the junk
 * "Podcast"-titled uploads that a keyword search returns).
 */
export async function trendingShows() {
  const langs = ["hindi", "english", "tamil"];
  const seen = new Set();
  const out = [];
  const batches = await Promise.all(
    langs.map((lang) =>
      call({
        __call: "content.getTopShows",
        languages: lang,
        page: "1",
        limit: "20",
      })
        .then((d) => (Array.isArray(d) ? d : d?.data || []))
        .catch(() => [])
    )
  );
  for (const batch of batches) {
    for (const raw of batch) {
      if (!raw || !raw.id) continue;
      const show = mapShow(raw);
      if (seen.has(show.id) || !show.title || show.title === "Podcast") continue;
      seen.add(show.id);
      out.push(show);
    }
  }
  return out.slice(0, 30);
}

/** Full show detail (with episodes) by token. Returns Podcast or null. */
export async function getShow(token) {
  const t = String(token || "").trim();
  if (!t) return null;
  try {
    const data = await call({
      __call: "webapi.get",
      token: t,
      type: "show",
      p: "0",
      n: "100",
      includeMetaTags: "0",
      api_version: "4",
    });
    if (!data) return null;

    const showObj = data.show_details || data.modules || data;
    const title = decodeEntities(
      data?.show_details?.title || data?.title || "Podcast"
    );
    const art = imageOf(data?.show_details || data);
    const podcastId = `jiosaavn:${t}`;

    const rawEpisodes =
      data?.episodes?.data ||
      data?.episodes ||
      data?.list ||
      [];
    const episodes = (Array.isArray(rawEpisodes) ? rawEpisodes : [])
      .filter((e) => e && e.id)
      .map((e) => mapEpisode(e, podcastId, title, art))
      .filter((e) => e.streamUrl || e.id);

    return {
      id: podcastId,
      saavnId: data?.show_details?.id || "",
      source: "jiosaavn",
      title,
      author: decodeEntities(
        data?.show_details?.more_info?.featured_artists ||
          data?.show_details?.subtitle ||
          ""
      ),
      image: art,
      artwork: art,
      description: decodeEntities(
        data?.show_details?.more_info?.description ||
          showObj?.description ||
          ""
      ),
      category: "Podcast",
      episodes,
      episodeCount: episodes.length,
    };
  } catch {
    return null;
  }
}

export default { searchShows, trendingShows, getShow };
