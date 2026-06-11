import axios from "axios";

/**
 * Shared MusicBrainz HTTP client.
 *
 * MusicBrainz asks clients to:
 *   - send a descriptive User-Agent,
 *   - make no more than ~1 request/second.
 *
 * The home screen fires many feeds in parallel, so we serialize requests
 * through a small queue (one every ~1100ms) and cache responses in-memory to
 * avoid hammering the API (which responds 503 on abuse).
 */

const BASE = "https://musicbrainz.org/ws/2";
const USER_AGENT = "AuraMusic/1.0 ( dev@example.com )";
const MIN_INTERVAL_MS = 1100;

const client = axios.create({
  baseURL: BASE,
  headers: { "User-Agent": USER_AGENT },
  timeout: 15000,
});

const cache = new Map(); // key -> { at, data }
const CACHE_TTL_MS = 1000 * 60 * 30; // 30 min

let queue = Promise.resolve();
let lastRequestAt = 0;

function sleep(ms) {
  return new Promise((r) => setTimeout(r, ms));
}

function cacheKey(path, params) {
  return path + "?" + JSON.stringify(params || {});
}

/**
 * Throttled, cached GET against the MusicBrainz API.
 * Always requests JSON (fmt=json).
 */
const inflight = new Map(); // key -> Promise (de-dupe concurrent identical requests)

export async function mbGet(path, params = {}) {
  const fullParams = { ...params, fmt: "json" };
  const key = cacheKey(path, fullParams);

  const cached = cache.get(key);
  if (cached && Date.now() - cached.at < CACHE_TTL_MS) {
    return cached.data;
  }

  // If the exact same request is already running, await it instead of enqueuing
  // a second one — halves work when feeds request the same artist concurrently.
  if (inflight.has(key)) return inflight.get(key);

  // Chain onto the queue so requests are serialized + rate limited.
  const run = queue.then(async () => {
    const wait = MIN_INTERVAL_MS - (Date.now() - lastRequestAt);
    if (wait > 0) await sleep(wait);
    lastRequestAt = Date.now();
    const res = await client.get(path, { params: fullParams });
    return res.data;
  });

  // Keep the queue alive even if this request rejects.
  queue = run.catch(() => {});

  const tracked = run
    .then((data) => {
      cache.set(key, { at: Date.now(), data });
      return data;
    })
    .finally(() => inflight.delete(key));

  inflight.set(key, tracked);
  return tracked;
}
