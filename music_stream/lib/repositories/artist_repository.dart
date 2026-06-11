import '../models/artist.dart';
import '../services/api/api_client.dart';
import '../services/api/api_endpoints.dart';

/// Artist details via `GET /artist/:id`, plus optional discovery feeds.
class ArtistRepository {
  ArtistRepository(this._api);
  final ApiClient _api;

  Future<Artist> getArtist(String id) async {
    final map = await _api.getMap(ApiEndpoints.artist(id));
    return Artist.fromJson(map);
  }

  Future<List<Artist>> trendingArtists() async {
    try {
      final list = await _api.getList(ApiEndpoints.trendingArtists);
      return list.map(Artist.fromJson).toList();
    } catch (_) {
      return const [];
    }
  }
}
