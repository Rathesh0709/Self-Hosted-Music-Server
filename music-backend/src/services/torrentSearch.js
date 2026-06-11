import { searchProwlarr } from "./prowlarr.js";
import { rememberMagnet } from "./magnetCache.js";

/**
 * Search for music torrents via Prowlarr, prefer audio releases, and cache the
 * infoHash -> magnet mapping so /stream can resolve a full magnet later.
 *
 * `query` is the free-text search ("artist track" or just a title).
 */
export async function findMusicTorrent(query) {
  const results = await searchProwlarr(query);

  // Cache every infoHash -> magnet we saw.
  for (const r of results) {
    rememberMagnet(r.infoHash, r.magnetUrl);
  }

  const q = String(query || "").toLowerCase();

  const audioResults = results
    .filter((r) => {
      const title = r.title.toLowerCase();
      return (
        title.includes("mp3") ||
        title.includes("flac") ||
        title.includes("320kbps") ||
        title.includes("16-bit") ||
        title.includes("24-bit") ||
        (q && title.includes(q))
      );
    })
    .sort((a, b) => b.seeders - a.seeders);

  const ranked =
    audioResults.length > 0
      ? audioResults
      : results.sort((a, b) => b.seeders - a.seeders);

  return ranked;
}

/** Map a Prowlarr result into the Flutter Track shape (carries infoHash). */
export function torrentResultToTrack(r) {
  return {
    id: r.infoHash,
    title: r.title,
    artist: r.source || "Torrent",
    album: "",
    artwork: "",
    infoHash: r.infoHash,
    fileIdx: 0,
    streamUrl: null,
    size: r.size,
    seeders: r.seeders,
  };
}
