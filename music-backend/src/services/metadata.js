import { MusicBrainzApi } from "musicbrainz-api";

const mbApi = new MusicBrainzApi({
  appName: "music-server",
  appVersion: "1.0.0",
  appContactInfo: "dev@example.com"
});

export async function searchArtist(query) {
  const result = await mbApi.searchArtist(query);

  return result.artists;
}