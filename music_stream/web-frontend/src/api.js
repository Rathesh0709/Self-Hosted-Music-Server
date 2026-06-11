const API_BASE = 'http://localhost:3000';

export async function searchMusic(query) {
  const res = await fetch(`${API_BASE}/search?q=${encodeURIComponent(query)}`);
  if (!res.ok) throw new Error('Search failed');
  return res.json();
}

export async function getArtistAlbums(artistId) {
  const res = await fetch(`${API_BASE}/artist/${encodeURIComponent(artistId)}`);
  if (!res.ok) throw new Error('Failed to fetch artist albums');
  return res.json();
}

export async function getAlbumTracks(albumId) {
  const res = await fetch(`${API_BASE}/album/${encodeURIComponent(albumId)}`);
  if (!res.ok) throw new Error('Failed to fetch album tracks');
  return res.json();
}

export async function findTorrent(artist, track) {
  const res = await fetch(
    `${API_BASE}/torrent-search?artist=${encodeURIComponent(artist)}&track=${encodeURIComponent(track)}`
  );
  if (!res.ok) throw new Error('Torrent search failed');
  return res.json();
}

export function getStreamUrl(magnetLink) {
  return `${API_BASE}/stream?magnet=${encodeURIComponent(magnetLink)}`;
}
