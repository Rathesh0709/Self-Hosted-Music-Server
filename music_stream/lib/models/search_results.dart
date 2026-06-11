import '../../core/utils/json_utils.dart';
import 'album.dart';
import 'artist.dart';
import 'podcast.dart';
import 'track.dart';

/// Aggregated, category-grouped result for the search screen.
class SearchResults {
  const SearchResults({
    this.tracks = const [],
    this.artists = const [],
    this.albums = const [],
    this.podcasts = const [],
  });

  final List<Track> tracks;
  final List<Artist> artists;
  final List<Album> albums;
  final List<Podcast> podcasts;

  bool get isEmpty =>
      tracks.isEmpty &&
      artists.isEmpty &&
      albums.isEmpty &&
      podcasts.isEmpty;

  int get total =>
      tracks.length + artists.length + albums.length + podcasts.length;

  /// Tolerant of two backend shapes:
  ///   1) { tracks: [...], artists: [...], albums: [...], podcasts: [...] }
  ///   2) { results: [ { type: 'track'|'artist'|... , ... } ] }
  factory SearchResults.fromJson(Map<String, dynamic> json) {
    if (json['results'] is List) {
      final tracks = <Track>[];
      final artists = <Artist>[];
      final albums = <Album>[];
      final podcasts = <Podcast>[];
      for (final item in JsonUtils.listOfMaps(json['results'])) {
        switch (JsonUtils.str(item['type']).toLowerCase()) {
          case 'artist':
            artists.add(Artist.fromJson(item));
          case 'album':
          case 'single':
          case 'ep':
            albums.add(Album.fromJson(item));
          case 'podcast':
            podcasts.add(Podcast.fromJson(item));
          default:
            tracks.add(Track.fromJson(item));
        }
      }
      return SearchResults(
        tracks: tracks,
        artists: artists,
        albums: albums,
        podcasts: podcasts,
      );
    }

    return SearchResults(
      tracks:
          JsonUtils.listOfMaps(json['tracks']).map(Track.fromJson).toList(),
      artists:
          JsonUtils.listOfMaps(json['artists']).map(Artist.fromJson).toList(),
      albums:
          JsonUtils.listOfMaps(json['albums']).map(Album.fromJson).toList(),
      podcasts: JsonUtils.listOfMaps(json['podcasts'])
          .map(Podcast.fromJson)
          .toList(),
    );
  }
}
