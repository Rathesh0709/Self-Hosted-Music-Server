import path from "path";
import { fileURLToPath } from "url";
import WebTorrent from "webtorrent";

/**
 * Server-side torrent manager.
 *
 * WebTorrent downloads pieces into a server cache dir (.torrent-cache) and we
 * stream the requested file out over HTTP with range support — so playback can
 * start before the download finishes ("stream while downloading").
 */

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const DOWNLOAD_DIR = path.resolve(__dirname, "../../.torrent-cache");

const client = new WebTorrent();
client.on("error", (err) => {
  // Swarm-level errors shouldn't crash the process.
  console.error("[WebTorrent] client error:", err.message);
});

const adding = new Map(); // infoHash/magnet -> Promise<torrent>

function infoHashFromMagnet(magnet) {
  const m = String(magnet || "").match(/urn:btih:([a-zA-Z0-9]+)/i);
  return m ? m[1].toLowerCase() : null;
}

const METADATA_TIMEOUT_MS = 25000;

/** Resolve once the torrent has file metadata, else reject after a timeout. */
function waitForMetadata(torrent, ms = METADATA_TIMEOUT_MS) {
  if (torrent.files && torrent.files.length) return Promise.resolve(torrent);
  return new Promise((resolve, reject) => {
    const done = () => {
      clearTimeout(timer);
      torrent.removeListener("metadata", onMeta);
      torrent.removeListener("ready", onMeta);
    };
    const onMeta = () => {
      if (torrent.files && torrent.files.length) {
        done();
        resolve(torrent);
      }
    };
    const timer = setTimeout(() => {
      done();
      reject(new Error("Torrent metadata timeout (no peers?)"));
    }, ms);
    torrent.on("metadata", onMeta);
    torrent.on("ready", onMeta);
  });
}

/** Add (or reuse) a torrent and resolve once it has metadata (files known). */
export async function addTorrent(magnet) {
  const hash = infoHashFromMagnet(magnet) || magnet;

  // Already in the client? Reuse it (waiting for metadata if needed).
  const existing = await Promise.resolve(client.get(hash)).catch(() => null);
  if (existing) {
    if (existing.files && existing.files.length) return existing;
    return waitForMetadata(existing);
  }

  // De-dupe concurrent adds of the same torrent.
  if (adding.has(hash)) return adding.get(hash);

  const promise = new Promise((resolve, reject) => {
    let torrent;
    let settled = false;
    const timer = setTimeout(() => {
      if (settled) return;
      settled = true;
      // Destroy the dead torrent so it doesn't poison the client (which would
      // cause "Cannot add duplicate torrent" + 0-file responses on retry).
      if (torrent) {
        try {
          torrent.destroy();
        } catch (_) {/* ignore */}
      }
      reject(new Error("Torrent metadata timeout (no peers?)"));
    }, METADATA_TIMEOUT_MS);

    try {
      torrent = client.add(magnet, { path: DOWNLOAD_DIR }, (t) => {
        if (settled) return;
        if (!(t.files && t.files.length)) return; // wait for real metadata
        settled = true;
        clearTimeout(timer);
        console.log(`[WebTorrent] ready: ${t.infoHash} (${t.files.length} files)`);
        resolve(t);
      });
    } catch (err) {
      // Likely "Cannot add duplicate torrent" — reuse the existing one.
      const ex = client.get(hash);
      if (ex) {
        clearTimeout(timer);
        settled = true;
        waitForMetadata(ex).then(resolve, reject);
        return;
      }
      clearTimeout(timer);
      settled = true;
      reject(err);
    }
  }).finally(() => adding.delete(hash));

  adding.set(hash, promise);
  return promise;
}

export async function getTorrent(infoHash) {
  return Promise.resolve(client.get(infoHash)).catch(() => null);
}

const AUDIO_EXTS = ["mp3", "flac", "wav", "m4a", "ogg", "aac", "opus", "wma"];

function isAudio(file) {
  const ext = file.name.split(".").pop().toLowerCase();
  return AUDIO_EXTS.includes(ext);
}

/**
 * Pick the file to stream. Prefer the explicit fileIdx; if it isn't audio (or
 * is out of range) fall back to the largest audio file, then the largest file.
 */
export function pickFile(torrent, fileIdx) {
  if (
    Number.isInteger(fileIdx) &&
    fileIdx >= 0 &&
    fileIdx < torrent.files.length &&
    isAudio(torrent.files[fileIdx])
  ) {
    return torrent.files[fileIdx];
  }
  return getAudioFile(torrent);
}

export function getAudioFile(torrent) {
  const audioFiles = torrent.files.filter(isAudio);
  const pool = audioFiles.length ? audioFiles : torrent.files;
  if (!pool.length) return null;
  return pool.reduce((a, b) => (a.length > b.length ? a : b));
}

export function contentTypeFor(file) {
  const ext = file.name.split(".").pop().toLowerCase();
  return (
    {
      mp3: "audio/mpeg",
      m4a: "audio/mp4",
      aac: "audio/aac",
      flac: "audio/flac",
      wav: "audio/wav",
      ogg: "audio/ogg",
      opus: "audio/opus",
    }[ext] || "application/octet-stream"
  );
}
