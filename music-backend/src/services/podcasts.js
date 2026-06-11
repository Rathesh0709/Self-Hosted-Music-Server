import fs from "fs";
import path from "path";
import { fileURLToPath } from "url";
import { Parser } from "xml2js";

/**
 * Parses the RSS feeds in music-backend/rss/ into Podcast + Episode objects
 * shaped for the Flutter app (lib/models/podcast.dart).
 *
 * Episodes carry a direct `streamUrl` (the <enclosure> MP3), so the app's
 * AuraAudioHandler streams them without any torrent involvement.
 *
 * Feeds are parsed once at startup and cached in-memory.
 */

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const RSS_DIR = path.resolve(__dirname, "../../rss");

const parser = new Parser({
  explicitArray: false,
  mergeAttrs: false,
  trim: true,
});

let podcastsById = new Map(); // id -> Podcast (with episodes)
let loaded = false;

function first(v) {
  return Array.isArray(v) ? v[0] : v;
}

function text(node) {
  if (node == null) return "";
  if (typeof node === "string") return node;
  if (typeof node === "object" && "_" in node) return node._;
  return String(node);
}

function attr(node, name) {
  if (!node) return "";
  if (node.$ && node.$[name] != null) return node.$[name];
  return "";
}

function slugify(str) {
  return String(str || "")
    .toLowerCase()
    .normalize("NFKD")
    .replace(/[^\w\s-]/g, "")
    .trim()
    .replace(/[\s_]+/g, "-")
    .replace(/-+/g, "-")
    .slice(0, 60) || "podcast";
}

/** "HH:MM:SS" | "MM:SS" | "3600" (seconds) -> milliseconds. */
function parseDurationMs(raw) {
  if (!raw) return 0;
  const s = String(raw).trim();
  if (/^\d+$/.test(s)) return parseInt(s, 10) * 1000;
  const parts = s.split(":").map((p) => parseInt(p, 10) || 0);
  let seconds = 0;
  for (const p of parts) seconds = seconds * 60 + p;
  return seconds * 1000;
}

function channelImage(channel) {
  const itunesImg = attr(channel["itunes:image"], "href");
  if (itunesImg) return itunesImg;
  const img = channel.image;
  if (img && img.url) return text(img.url);
  return "";
}

function mapEpisode(item, podcastId, podcastName, fallbackArt) {
  const enclosure = first(item.enclosure);
  const streamUrl = attr(enclosure, "url");
  const epImage = attr(item["itunes:image"], "href");
  const guid = text(first(item.guid)) || streamUrl || text(item.title);

  return {
    id: guid,
    title: text(item.title) || "Episode",
    podcastId,
    podcastName,
    description: text(item.description) || text(item["itunes:summary"]),
    image: epImage || fallbackArt,
    streamUrl,
    durationMs: parseDurationMs(text(item["itunes:duration"])),
    publishedAt: text(item.pubDate)
      ? new Date(text(item.pubDate)).toISOString()
      : null,
  };
}

function mapChannel(channel) {
  const title = text(channel.title) || "Podcast";
  const id = slugify(title);
  const artwork = channelImage(channel);
  const author = text(channel["itunes:author"]) || text(channel.author) || "";
  const description =
    text(channel.description) || text(channel["itunes:summary"]) || "";

  let category = "";
  const cat = channel["itunes:category"];
  if (cat) category = attr(first(cat), "text");

  const rawItems = channel.item
    ? Array.isArray(channel.item)
      ? channel.item
      : [channel.item]
    : [];
  const episodes = rawItems.map((it) =>
    mapEpisode(it, id, title, artwork)
  );

  return {
    id,
    title,
    author,
    artwork,
    description,
    category,
    episodes,
    episodeCount: episodes.length,
  };
}

/** Parse all feeds in rss/ (idempotent). */
export async function loadPodcasts() {
  if (loaded) return;
  podcastsById = new Map();

  let files = [];
  try {
    files = fs
      .readdirSync(RSS_DIR)
      .filter((f) => !f.startsWith("."))
      .map((f) => path.join(RSS_DIR, f))
      .filter((f) => fs.statSync(f).isFile());
  } catch (err) {
    console.error("[podcasts] cannot read rss dir:", err.message);
  }

  for (const file of files) {
    try {
      const xml = fs.readFileSync(file, "utf-8");
      const parsed = await parser.parseStringPromise(xml);
      const channel = parsed?.rss?.channel;
      if (!channel) continue;
      const channels = Array.isArray(channel) ? channel : [channel];
      for (const ch of channels) {
        const podcast = mapChannel(ch);
        // De-dupe by id; keep the one with more episodes.
        const existing = podcastsById.get(podcast.id);
        if (!existing || podcast.episodeCount > existing.episodeCount) {
          podcastsById.set(podcast.id, podcast);
        }
      }
    } catch (err) {
      console.error(`[podcasts] failed to parse ${path.basename(file)}:`, err.message);
    }
  }

  loaded = true;
  console.log(`[podcasts] loaded ${podcastsById.size} podcast(s)`);
}

/** All podcasts (summaries include episodes; dataset is small). */
export async function getPodcasts() {
  await loadPodcasts();
  return Array.from(podcastsById.values());
}

/** Single podcast with full episode list. */
export async function getPodcast(id) {
  await loadPodcasts();
  return podcastsById.get(id) || null;
}

/** Title/author substring match for the search endpoint. */
export async function searchPodcasts(query) {
  await loadPodcasts();
  const q = String(query || "").toLowerCase().trim();
  if (!q) return [];
  return Array.from(podcastsById.values()).filter(
    (p) =>
      p.title.toLowerCase().includes(q) ||
      p.author.toLowerCase().includes(q) ||
      p.description.toLowerCase().includes(q)
  );
}
