import { releaseGroupCover } from "./coverart.js";

/**
 * Transformers that map raw MusicBrainz entities into the JSON shapes the
 * Flutter app's models expect. See lib/models/*.dart + lib/core/utils/json_utils.dart.
 *
 * Frontend conventions:
 *   - ids from `id`/`_id`
 *   - images from `image`/`cover`/`artwork`/`thumbnail`/`picture`
 *   - durations as `durationMs` or `duration` (seconds)
 *   - albums carry `type` ('album' | 'single' | 'ep') and `artwork`
 */

function primaryArtistName(entity) {
  const credit = entity["artist-credit"];
  if (Array.isArray(credit) && credit.length) {
    return credit.map((c) => c.name || c.artist?.name).filter(Boolean).join(", ");
  }
  return entity.artist || "";
}

function yearOf(dateStr) {
  if (!dateStr) return null;
  const m = String(dateStr).match(/^(\d{4})/);
  return m ? parseInt(m[1], 10) : null;
}

function albumType(rg) {
  const t = (rg["primary-type"] || "album").toLowerCase();
  if (t === "single") return "single";
  if (t === "ep") return "ep";
  return "album";
}

/** release-group -> Album shape. */
export function mapReleaseGroupToAlbum(rg) {
  return {
    id: rg.id,
    title: rg.title || "Unknown Album",
    artist: primaryArtistName(rg) || "Unknown Artist",
    artwork: releaseGroupCover(rg.id),
    year: yearOf(rg["first-release-date"]),
    type: albumType(rg),
    trackCount: rg.count || 0,
  };
}

/** artist -> Artist (summary) shape. */
export function mapArtistSummary(a) {
  return {
    id: a.id,
    name: a.name || "Unknown Artist",
    image: "",
    bio: a.disambiguation || "",
  };
}

/** recording -> Track shape. */
export function mapRecordingToTrack(rec) {
  const release = rec.releases?.[0];
  return {
    id: rec.id,
    title: rec.title || "Unknown",
    artist: primaryArtistName(rec) || "Unknown Artist",
    album: release?.title || "",
    albumId: release?.["release-group"]?.id || release?.id || "",
    artwork: release?.["release-group"]?.id
      ? releaseGroupCover(release["release-group"].id)
      : "",
    durationMs: rec.length || 0,
  };
}
