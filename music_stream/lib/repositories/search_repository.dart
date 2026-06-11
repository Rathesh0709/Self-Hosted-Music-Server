import '../models/search_results.dart';
import '../models/track.dart';
import '../services/api/api_client.dart';
import '../services/api/api_endpoints.dart';

/// Search + torrent-search backed by `GET /search` and `GET /torrent/search`.
class SearchRepository {
  SearchRepository(this._api);
  final ApiClient _api;

  Future<SearchResults> search(String query) async {
    final map = await _api.getMap(ApiEndpoints.search, query: {'q': query});
    return SearchResults.fromJson(map);
  }

  /// Raw torrent search → list of playable tracks (each carrying infoHash).
  Future<List<Track>> torrentSearch(String query) async {
    final list =
        await _api.getList(ApiEndpoints.torrentSearch, query: {'q': query});
    return list.map(Track.fromJson).toList();
  }

  /// Other playable songs by the same artist as [seed], for building the queue
  /// when a song is played from search. Searches by artist name (which returns
  /// resolved stream URLs) and keeps only same-artist, playable tracks.
  Future<List<Track>> artistTracks(Track seed) async {
    final artist = seed.artistName.split(',').first.trim();
    if (artist.isEmpty || artist == 'Unknown Artist') return const [];
    try {
      final results = await search(artist);
      final wanted = artist.toLowerCase();
      return results.tracks
          .where((t) =>
              t.id != seed.id &&
              (t.streamUrl?.isNotEmpty ?? false) &&
              t.artistName.toLowerCase().contains(wanted))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  /// Related songs for autoplay radio (continues playback at end of queue).
  Future<List<Track>> relatedTracks(Track t) async {
    try {
      final list = await _api.getList(ApiEndpoints.related, query: {
        'id': t.id,
        'artist': t.artistName,
        'title': t.title,
      });
      return list.map(Track.fromJson).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<String>> trendingSearches() async {
    try {
      final data = await _api.getJson(ApiEndpoints.trendingSearches);
      if (data is List) return data.map((e) => e.toString()).toList();
      if (data is Map && data['results'] is List) {
        return (data['results'] as List).map((e) => e.toString()).toList();
      }
    } catch (_) {/* optional endpoint */}
    return const [];
  }
}
