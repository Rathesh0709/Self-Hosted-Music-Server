import fs from "fs";
import path from "path";
import { fileURLToPath } from "url";

/**
 * Disk-backed cache for the discovery feeds.
 *
 * Discovery is expensive (many throttled MusicBrainz calls), so we compute it
 * once, persist it to data/discovery.json, and serve subsequent requests from
 * memory instantly. On boot we load the file so the very first request is fast.
 */

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const DATA_DIR = path.resolve(__dirname, "../../data");
const FILE = path.join(DATA_DIR, "discovery.json");

let mem = {}; // key -> array/object

export function loadDiscoveryCache() {
  try {
    if (fs.existsSync(FILE)) {
      mem = JSON.parse(fs.readFileSync(FILE, "utf-8")) || {};
      console.log(`[discovery] loaded cache (${Object.keys(mem).length} feeds)`);
    }
  } catch (err) {
    console.error("[discovery] failed to load cache:", err.message);
    mem = {};
  }
}

export function getCached(key) {
  return mem[key];
}

export function hasCached(key) {
  return Object.prototype.hasOwnProperty.call(mem, key);
}

export function setCached(key, value) {
  mem[key] = value;
}

export function persistDiscoveryCache() {
  try {
    if (!fs.existsSync(DATA_DIR)) fs.mkdirSync(DATA_DIR, { recursive: true });
    fs.writeFileSync(FILE, JSON.stringify(mem, null, 2));
    console.log("[discovery] cache persisted");
  } catch (err) {
    console.error("[discovery] failed to persist cache:", err.message);
  }
}
