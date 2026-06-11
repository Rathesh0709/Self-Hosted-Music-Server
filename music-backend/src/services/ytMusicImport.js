import { spawn } from "child_process";

/**
 * YouTube / YouTube Music playlist import via yt-dlp.
 *
 * Lists a playlist's items without resolving stream URLs (--flat-playlist), then
 * normalizes each entry into { title, artist, duration }. Stream URLs are
 * resolved lazily at play time by the existing resolver (yt-dlp fallback).
 */

const YT_DLP_PATH = process.env.YT_DLP_PATH;
const PYTHON = process.env.PYTHON_PATH || "python";
const TIMEOUT_MS = 60000;

function ytCommand(args) {
  if (YT_DLP_PATH) return { cmd: YT_DLP_PATH, args };
  return { cmd: PYTHON, args: ["-m", "yt_dlp", ...args] };
}

/** Extract a YouTube/YT Music playlist id from a URL or bare id. */
export function extractPlaylistId(input) {
  const s = String(input || "").trim();
  if (!s) return null;
  const m = s.match(/[?&]list=([a-zA-Z0-9_-]+)/);
  if (m) return m[1];
  if (/^[a-zA-Z0-9_-]+$/.test(s)) return s;
  return null;
}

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

// YT Music auto-generated artist channels end in " - Topic"; clean those.
function cleanArtist(name) {
  return String(name || "")
    .replace(/\s*-\s*Topic$/i, "")
    .trim();
}

// "Artist - Title" video titles -> just the song title when uploader is generic.
function splitTitle(rawTitle, artist) {
  const title = String(rawTitle || "").trim();
  if (artist && title.toLowerCase().startsWith(artist.toLowerCase() + " - ")) {
    return title.slice(artist.length + 3).trim();
  }
  return title;
}

/**
 * Fetch a YouTube/YT Music playlist as { name, tracks:[{title,artist,duration}] }.
 */
export async function importYtMusicPlaylist(url) {
  const id = extractPlaylistId(url);
  if (!id) throw new Error("Could not parse a YouTube playlist id from the URL");

  const out = await runYtDlp([
    "--flat-playlist",
    "--dump-json",
    "--no-warnings",
    `https://www.youtube.com/playlist?list=${id}`,
  ]);

  let name = "YouTube Playlist";
  const tracks = [];
  for (const line of out.trim().split("\n")) {
    const l = line.trim();
    if (!l.startsWith("{")) continue;
    let v;
    try {
      v = JSON.parse(l);
    } catch {
      continue;
    }
    if (v.playlist_title || v.playlist) name = v.playlist_title || v.playlist;
    const title = v.title;
    if (!title || title === "[Deleted video]" || title === "[Private video]") {
      continue;
    }
    const artist = cleanArtist(v.uploader || v.channel || v.artist || "");
    tracks.push({
      title: splitTitle(title, artist),
      artist,
      duration: v.duration ? Math.round(v.duration) : 0,
    });
  }

  return { name, tracks };
}

export default { importYtMusicPlaylist, extractPlaylistId };
