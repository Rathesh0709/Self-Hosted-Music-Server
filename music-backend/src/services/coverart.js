/**
 * Cover Art Archive helpers.
 *
 * CAA serves cover images by MusicBrainz release-group / release id. The URLs
 * 307-redirect to the actual image host, which the Flutter `cached_network_image`
 * widget follows transparently — so we only need to hand the app a URL string.
 *
 * We don't verify existence (that would cost a request per image and blow the
 * rate budget); a missing cover just 404s and the app shows its placeholder.
 */

const CAA = "https://coverartarchive.org";

/** Front cover for a release-group, sized to 250px. */
export function releaseGroupCover(releaseGroupId, size = 250) {
  if (!releaseGroupId) return "";
  return `${CAA}/release-group/${releaseGroupId}/front-${size}`;
}

/** Front cover for a specific release, sized to 250px. */
export function releaseCover(releaseId, size = 250) {
  if (!releaseId) return "";
  return `${CAA}/release/${releaseId}/front-${size}`;
}
