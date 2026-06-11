import { searchSongs } from "./jiosaavn.js";

/**
 * Playlist matcher — maps imported { title, artist } tracks onto JioSaavn songs.
 *
 * For each track we search JioSaavn and accept the best result when its title is
 * similar enough. Matched tracks carry a direct streamUrl (instant playback);
 * unmatched tracks are kept with source 'yt-dlp' so the resolver finds audio at
 * play time. Runs with a small concurrency limit to avoid rate limiting.
 */

const CONCURRENCY = 3;
const TITLE_THRESHOLD = 0.5;

function norm(s) {
  return String(s || "")
    .toLowerCase()
    .replace(/\(.*?\)|\[.*?\]/g, " ") // drop "(feat...)", "[remix]"
    .replace(/[^a-z0-9\s]/g, " ")
    .replace(/\s+/g, " ")
    .trim();
}

// Token overlap (Jaccard) — cheap and robust to word order / extra words.
function similarity(a, b) {
  const ta = new Set(norm(a).split(" ").filter(Boolean));
  const tb = new Set(norm(b).split(" ").filter(Boolean));
  if (!ta.size || !tb.size) return 0;
  let inter = 0;
  for (const t of ta) if (tb.has(t)) inter++;
  return inter / (ta.size + tb.size - inter);
}

// Strip common video-title noise so JioSaavn search isn't thrown off by
// "(Official Music Video)", "[Lyrics]", "| HD", "feat. ...", etc.
function cleanForQuery(s) {
  return String(s || "")
    .replace(/\(.*?\)|\[.*?\]/g, " ")
    .replace(/\b(official|music|video|audio|lyric|lyrics|hd|hq|mv|m\/v|visualizer|remaster(ed)?)\b/gi, " ")
    .replace(/\bfeat\.?\b.*$/i, " ")
    .replace(/\bft\.?\b.*$/i, " ")
    .replace(/[|–—-]+/g, " ")
    .replace(/\s+/g, " ")
    .trim();
}

/** Best JioSaavn match for one imported track, or an unmatched fallback. */
async function matchOne(track) {
  const title = String(track.title || "").trim();
  const artist = String(track.artist || "").trim();
  const query = [artist, cleanForQuery(title)].filter(Boolean).join(" ").trim();

  const fallback = {
    id: `import:${norm(artist)}|${norm(title)}`,
    title,
    artist: artist || "Unknown Artist",
    album: track.album || "",
    image: "",
    durationMs: (track.duration || 0) * 1000,
    streamUrl: null,
    source: "yt-dlp",
    matched: false,
  };

  if (!query) return fallback;

  let results = [];
  try {
    results = await searchSongs(query, { limit: 5 });
  } catch {
    return fallback;
  }
  if (!results.length) return fallback;

  // Score by title similarity, nudged by artist similarity to break ties.
  let best = null;
  let bestScore = 0;
  for (const r of results) {
    const score =
      similarity(title, r.title) * 0.8 +
      similarity(artist, r.artist) * 0.2;
    if (score > bestScore) {
      bestScore = score;
      best = r;
    }
  }

  if (!best || bestScore < TITLE_THRESHOLD || !best.streamUrl) return fallback;

  return { ...best, matched: true };
}

/** Run `worker` over `items` with a fixed concurrency, preserving order. */
async function mapLimit(items, limit, worker) {
  const out = new Array(items.length);
  let i = 0;
  async function run() {
    while (i < items.length) {
      const idx = i++;
      out[idx] = await worker(items[idx], idx);
    }
  }
  await Promise.all(Array.from({ length: Math.min(limit, items.length) }, run));
  return out;
}

/**
 * Match an array of { title, artist } tracks.
 * @returns {Promise<{tracks:Array, matched:number, total:number}>}
 */
export async function matchTracks(tracks) {
  const list = Array.isArray(tracks) ? tracks : [];
  const mapped = await mapLimit(list, CONCURRENCY, matchOne);
  const matched = mapped.filter((t) => t.matched).length;
  return { tracks: mapped, matched, total: list.length };
}

export default { matchTracks };
