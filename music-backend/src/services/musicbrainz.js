import { mbGet } from "./mbClient.js";
import { releaseGroupCover } from "./coverart.js";
import {
  mapReleaseGroupToAlbum,
  mapRecordingToTrack,
} from "./shape.js";

/**
 * Artist + album detail, shaped for the Flutter app.
 *   GET /artist/:id  -> getArtist(id)
 *   GET /album/:id   -> getAlbum(id)   (id = release-group MBID)
 */

/** All album-type release-groups for an artist, sorted by release date. */
export async function getArtistReleaseGroups(artistId) {
  const data = await mbGet("/release-group", {
    artist: artistId,
    limit: 100,
  });
  return (data["release-groups"] || []).sort((a, b) =>
    (a["first-release-date"] || "").localeCompare(b["first-release-date"] || "")
  );
}

/** Full artist detail: info + albums + a few popular tracks. */
export async function getArtist(artistId) {
  const artist = await mbGet(`/artist/${artistId}`, {
    inc: "url-rels",
  });

  const releaseGroups = await getArtistReleaseGroups(artistId);
  const albums = releaseGroups.map(mapReleaseGroupToAlbum);

  // Popular tracks: recordings credited to the artist (best-effort).
  let popularTracks = [];
  try {
    const recs = await mbGet("/recording", {
      artist: artistId,
      limit: 15,
    });
    popularTracks = (recs.recordings || []).map(mapRecordingToTrack);
  } catch (_) {
    /* optional */
  }

  // Artist image: fall back to the first album's cover art.
  const image = albums.find((a) => a.artwork)?.artwork || "";

  return {
    id: artist.id,
    name: artist.name || "Unknown Artist",
    image,
    banner: "",
    bio: artist.disambiguation || "",
    albums,
    popularTracks,
    similarArtists: [],
  };
}

/**
 * Full album detail. `albumId` is a release-group MBID. We resolve to a
 * concrete release to read its track list.
 */
export async function getAlbum(albumId) {
  const group = await mbGet(`/release-group/${albumId}`, {
    inc: "releases artist-credits",
  });

  const release = group.releases?.[0];
  if (!release) {
    return {
      id: albumId,
      title: group.title || "Unknown Album",
      artist: artistCreditName(group),
      artwork: releaseGroupCover(albumId),
      year: yearOf(group["first-release-date"]),
      tracks: [],
    };
  }

  const releaseData = await mbGet(`/release/${release.id}`, {
    inc: "recordings artist-credits",
  });

  const media = releaseData.media || [];
  const artwork = releaseGroupCover(albumId);
  const artist = artistCreditName(releaseData) || artistCreditName(group);

  const tracks = [];
  for (const medium of media) {
    for (const t of medium.tracks || []) {
      tracks.push({
        id: t.recording?.id || t.id,
        title: t.title || t.recording?.title || "Unknown",
        artist,
        album: releaseData.title || group.title || "",
        albumId,
        artwork,
        durationMs: t.length || t.recording?.length || 0,
        trackNumber: parseInt(t.number, 10) || t.position || 0,
        // infoHash/fileIdx resolved on play via /torrent/search; null here.
        infoHash: null,
        fileIdx: null,
      });
    }
  }

  return {
    id: albumId,
    title: group.title || releaseData.title || "Unknown Album",
    artist,
    artwork,
    year: yearOf(group["first-release-date"] || releaseData.date),
    type: (group["primary-type"] || "album").toLowerCase(),
    trackCount: tracks.length,
    tracks,
  };
}

function artistCreditName(entity) {
  const credit = entity?.["artist-credit"];
  if (Array.isArray(credit) && credit.length) {
    return credit.map((c) => c.name || c.artist?.name).filter(Boolean).join(", ");
  }
  return "Unknown Artist";
}

function yearOf(dateStr) {
  if (!dateStr) return null;
  const m = String(dateStr).match(/^(\d{4})/);
  return m ? parseInt(m[1], 10) : null;
}
