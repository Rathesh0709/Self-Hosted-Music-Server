/**
 * In-memory map of infoHash -> magnet URI.
 *
 * The frontend only sends `infoHash`/`fileIdx` to /stream, but WebTorrent joins
 * a swarm faster with the full magnet (trackers + display name). /torrent/search
 * populates this map; /stream reads it (falling back to a bare magnet built from
 * the infoHash when unknown).
 */

const map = new Map(); // infoHash (lowercase) -> magnet

export function rememberMagnet(infoHash, magnet) {
  if (!infoHash || !magnet) return;
  map.set(infoHash.toLowerCase(), magnet);
}

export function magnetFor(infoHash) {
  if (!infoHash) return null;
  return map.get(infoHash.toLowerCase()) || null;
}

/** Bare magnet that lets WebTorrent find the swarm via DHT/public trackers. */
export function bareMagnet(infoHash) {
  const trackers = [
    "udp://tracker.opentrackr.org:1337/announce",
    "udp://open.tracker.cl:1337/announce",
    "udp://tracker.openbittorrent.com:6969/announce",
    "udp://exodus.desync.com:6969/announce",
  ];
  const tr = trackers.map((t) => `&tr=${encodeURIComponent(t)}`).join("");
  return `magnet:?xt=urn:btih:${infoHash}${tr}`;
}
