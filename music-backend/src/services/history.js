import fs from "fs";
import path from "path";
import { fileURLToPath } from "url";

/**
 * Account-level "recently played" history.
 *
 * Stored server-side (data/history.json) keyed by user id, so a user's recently
 * played list is universal across devices and survives on web — where local
 * (device) storage is unreliable. Each entry is a full track JSON so the home
 * feed can render and replay it without a second lookup.
 */

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const DATA_DIR = path.resolve(__dirname, "../../data");
const HISTORY_FILE = path.join(DATA_DIR, "history.json");

const MAX_PER_USER = 50;

function ensureStore() {
  if (!fs.existsSync(DATA_DIR)) fs.mkdirSync(DATA_DIR, { recursive: true });
  if (!fs.existsSync(HISTORY_FILE)) fs.writeFileSync(HISTORY_FILE, "{}");
}

function readAll() {
  ensureStore();
  try {
    return JSON.parse(fs.readFileSync(HISTORY_FILE, "utf-8")) || {};
  } catch {
    return {};
  }
}

function writeAll(data) {
  ensureStore();
  fs.writeFileSync(HISTORY_FILE, JSON.stringify(data, null, 2));
}

/** Most-recent-first list of track JSON for a user. */
export function getHistory(userId) {
  if (!userId) return [];
  const all = readAll();
  return Array.isArray(all[userId]) ? all[userId] : [];
}

/** Prepend a track (move-to-front, dedupe by id, capped). Returns the new list. */
export function addHistory(userId, track) {
  if (!userId || !track || !track.id) return getHistory(userId);
  const all = readAll();
  const current = Array.isArray(all[userId]) ? all[userId] : [];
  const next = [track, ...current.filter((t) => t && t.id !== track.id)].slice(
    0,
    MAX_PER_USER
  );
  all[userId] = next;
  writeAll(all);
  return next;
}

export default { getHistory, addHistory };
