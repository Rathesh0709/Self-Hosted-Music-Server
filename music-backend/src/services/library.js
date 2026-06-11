import { mbGet } from "./mbClient.js";
import {
  mapArtistSummary,
  mapReleaseGroupToAlbum,
  mapRecordingToTrack,
} from "./shape.js";

/**
 * Search backed by MusicBrainz, shaped for the Flutter app's SearchResults
 * model: { artists, albums, tracks }.
 *
 * MusicBrainz returns one recording per release a song appears on, so the raw
 * results are full of exact duplicates. We dedupe by a normalized key, keeping
 * the first hit — genuinely different versions ("Unplugged", "Orchestral")
 * survive because their titles differ.
 */

function norm(s) {
  return String(s || "")
    .toLowerCase()
    .replace(/\s+/g, " ")
    .trim();
}

// Order-independent artist key so "A, B" and "B, A" collapse together.
function artistKey(s) {
  return norm(s)
    .split(",")
    .map((x) => x.trim())
    .filter(Boolean)
    .sort()
    .join("|");
}

function dedupeBy(items, keyFn) {
  const seen = new Set();
  const out = [];
  for (const item of items) {
    const key = keyFn(item);
    if (key && seen.has(key)) continue;
    if (key) seen.add(key);
    out.push(item);
  }
  return out;
}

export async function searchArtists(query) {
  const data = await mbGet("/artist", { query, limit: 15 });
  const mapped = (data.artists || []).map(mapArtistSummary);
  return dedupeBy(mapped, (a) => norm(a.name)).slice(0, 10);
}

export async function searchAlbums(query) {
  const data = await mbGet("/release-group", { query, limit: 25 });
  const mapped = (data["release-groups"] || []).map(mapReleaseGroupToAlbum);
  return dedupeBy(mapped, (a) => `${norm(a.title)}|${artistKey(a.artist)}`).slice(0, 12);
}

export async function searchTracks(query) {
  const data = await mbGet("/recording", { query, limit: 50 });
  const mapped = (data.recordings || []).map(mapRecordingToTrack);
  return dedupeBy(mapped, (t) => `${norm(t.title)}|${artistKey(t.artist)}`).slice(0, 20);
}
