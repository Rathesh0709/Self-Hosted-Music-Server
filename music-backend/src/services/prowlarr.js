import axios from "axios";

const PROWLARR_URL = process.env.PROWLARR_URL || "http://localhost:9696";
const API_KEY = process.env.PROWLARR_API_KEY || "";

function extractInfoHash(magnet) {
  if (!magnet) return null;
  const match = magnet.match(/urn:btih:([a-zA-Z0-9]+)/i);
  return match ? match[1].toLowerCase() : null;
}

function parseSize(sizeBytes) {
  if (!sizeBytes) return 'Unknown Size';
  const mb = sizeBytes / (1024 * 1024);
  if (mb > 1024) return (mb / 1024).toFixed(2) + ' GB';
  return mb.toFixed(2) + ' MB';
}

export async function searchProwlarr(query) {
  try {
    console.log(`[Prowlarr] Searching: ${query}`);
    const response = await axios.get(`${PROWLARR_URL}/api/v1/search`, {
      params: { query },
      headers: { "X-Api-Key": API_KEY }
    });

    const results = response.data || [];
    console.log(`[Prowlarr] Found ${results.length} results`);

    const streams = [];
    const seenHashes = new Set();

    for (const result of results) {
      const magnetUrl = (result.guid && result.guid.startsWith('magnet:?')) ? result.guid : result.magnetUrl;
      const infoHash = (result.infoHash || extractInfoHash(magnetUrl))?.toLowerCase();
      
      if (infoHash && !seenHashes.has(infoHash)) {
        seenHashes.add(infoHash);
        
        streams.push({
          infoHash,
          title: result.title || 'Unknown Title',
          size: parseSize(result.size),
          sizeBytes: result.size || 0,
          seeders: result.seeders ? parseInt(result.seeders, 10) : 0,
          source: `Prowlarr | ${result.indexer || 'Unknown'}`,
          magnetUrl
        });
      }
    }

    return streams;
  } catch (err) {
    console.error('[Prowlarr] Search failed:', err.response?.data || err.message);
    return [];
  }
}
