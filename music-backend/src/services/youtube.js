import { spawn } from "child_process";

/**
 * YouTubeAudioService — audio fallback via yt-dlp (binary must be on PATH).
 *
 * Resolves the best audio-only stream URL for a search query with retries,
 * a hard timeout, and in-memory result caching. Returns a direct (time-limited)
 * googlevideo URL plus basic metadata; the /api/play route streams from it.
 *
 * Used only when JioSaavn has no match, so the slower path doesn't affect the
 * common case.
 */

// yt-dlp invocation. If YT_DLP_PATH is set we spawn it directly; otherwise we
// fall back to "python -m yt_dlp" (yt-dlp is commonly installed as a module,
// not a standalone binary on PATH).
const YT_DLP_PATH = process.env.YT_DLP_PATH;
const PYTHON = process.env.PYTHON_PATH || "python";
const TIMEOUT_MS = 8000;
const MAX_RETRIES = 2;

function ytCommand(args) {
  if (YT_DLP_PATH) return { cmd: YT_DLP_PATH, args };
  return { cmd: PYTHON, args: ["-m", "yt_dlp", ...args] };
}

// query -> { at, value } ; short TTL since googlevideo URLs expire.
const cache = new Map();
const CACHE_TTL_MS = 1000 * 60 * 30;

function runYtDlp(args, timeoutMs = TIMEOUT_MS) {
  return new Promise((resolve, reject) => {
    let stdout = "";
    let stderr = "";
    let done = false;

    const { cmd, args: fullArgs } = ytCommand(args);
    const child = spawn(cmd, fullArgs, { windowsHide: true });
    const timer = setTimeout(() => {
      if (done) return;
      done = true;
      child.kill("SIGKILL");
      reject(new Error("yt-dlp timeout"));
    }, timeoutMs);

    child.stdout.on("data", (d) => (stdout += d));
    child.stderr.on("data", (d) => (stderr += d));
    child.on("error", (err) => {
      if (done) return;
      done = true;
      clearTimeout(timer);
      reject(err);
    });
    child.on("close", (code) => {
      if (done) return;
      done = true;
      clearTimeout(timer);
      if (code === 0 && stdout.trim()) resolve(stdout);
      else reject(new Error(stderr.trim() || `yt-dlp exited ${code}`));
    });
  });
}

/**
 * Resolve the best audio for `query`.
 * @returns {Promise<{title,duration,thumbnail,url,source}|null>}
 */
export async function resolveAudio(query) {
  const cached = cache.get(query);
  if (cached && Date.now() - cached.at < CACHE_TTL_MS) return cached.value;

  const args = [
    "-j",
    "--no-warnings",
    "--no-playlist",
    "-f",
    "bestaudio[ext=m4a]/bestaudio/best",
    `ytsearch1:${query}`,
  ];

  let lastErr;
  for (let attempt = 0; attempt <= MAX_RETRIES; attempt++) {
    try {
      const out = await runYtDlp(args);
      // ytsearch may emit one JSON object (the first result).
      const line = out.trim().split("\n").find((l) => l.trim().startsWith("{"));
      if (!line) throw new Error("no result");
      const info = JSON.parse(line);
      const url =
        info.url ||
        info.requested_formats?.find((f) => f.acodec !== "none")?.url ||
        null;
      if (!url) throw new Error("no audio url");

      const value = {
        title: info.title || query,
        duration: info.duration || 0,
        thumbnail: info.thumbnail || "",
        url,
        source: "youtube",
      };
      cache.set(query, { at: Date.now(), value });
      return value;
    } catch (err) {
      lastErr = err;
    }
  }
  console.error(`[youtube] resolve failed for "${query}":`, lastErr?.message);
  return null;
}

/**
 * Search YouTube for N results (used as a podcast fallback). Returns lightweight
 * items without resolving stream URLs (resolved lazily on play via resolveAudio).
 * @returns {Promise<Array<{id,title,image,duration,webpageUrl}>>}
 */
export async function searchVideos(query, n = 10) {
  try {
    const out = await runYtDlp(
      [
        "-j",
        "--no-warnings",
        "--flat-playlist",
        `ytsearch${n}:${query}`,
      ],
      12000
    );
    return out
      .trim()
      .split("\n")
      .filter((l) => l.trim().startsWith("{"))
      .map((l) => {
        try {
          const v = JSON.parse(l);
          return {
            id: `youtube:${v.id}`,
            title: v.title || "",
            image:
              v.thumbnails?.[v.thumbnails.length - 1]?.url ||
              `https://i.ytimg.com/vi/${v.id}/hqdefault.jpg`,
            duration: v.duration || 0,
            webpageUrl: v.url || `https://www.youtube.com/watch?v=${v.id}`,
          };
        } catch {
          return null;
        }
      })
      .filter(Boolean);
  } catch (err) {
    console.error(`[youtube] searchVideos failed for "${query}":`, err.message);
    return [];
  }
}

/** Quick availability probe so the play route can skip yt-dlp cleanly. */
export async function isAvailable() {
  try {
    await runYtDlp(["--version"], 4000);
    return true;
  } catch {
    return false;
  }
}

export default { resolveAudio, isAvailable };
