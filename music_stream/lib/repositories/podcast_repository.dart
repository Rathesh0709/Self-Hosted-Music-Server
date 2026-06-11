import '../models/podcast.dart';
import '../services/api/api_client.dart';
import '../services/api/api_endpoints.dart';

class PodcastRepository {
  PodcastRepository(this._api);
  final ApiClient _api;

  Future<List<Podcast>> home() async {
    try {
      final list = await _api.getList(ApiEndpoints.podcastsHome);
      return list.map(Podcast.fromJson).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<Podcast> getPodcast(String id) async {
    final map = await _api.getMap(ApiEndpoints.podcast(id));
    return Podcast.fromJson(map);
  }

  Future<List<Podcast>> search(String query) async {
    final list = await _api.getList(
      ApiEndpoints.search,
      query: {'q': query, 'type': 'podcast'},
      key: 'podcasts',
    );
    return list.map(Podcast.fromJson).toList();
  }
}
