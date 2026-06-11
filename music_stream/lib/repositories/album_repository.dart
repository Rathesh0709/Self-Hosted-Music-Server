import '../models/album.dart';
import '../models/playlist.dart';
import '../models/track.dart';
import '../services/api/api_client.dart';
import '../services/api/api_endpoints.dart';

/// Albums via `GET /album/:id`, plus optional discovery feeds for the
/// Home screen. Discovery endpoints degrade to empty lists when absent.
class AlbumRepository {
  AlbumRepository(this._api);
  final ApiClient _api;

  Future<Album> getAlbum(String id) async {
    final map = await _api.getMap(ApiEndpoints.album(id));
    return Album.fromJson(map);
  }

  Future<List<Album>> popularAlbums() => _albumFeed(ApiEndpoints.popularAlbums);
  Future<List<Album>> newReleases() => _albumFeed(ApiEndpoints.newReleases);

  Future<List<Album>> _albumFeed(String path) async {
    try {
      final list = await _api.getList(path);
      return list.map(Album.fromJson).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<Track>> recommended() => _trackFeed(ApiEndpoints.recommended);
  Future<List<Track>> hindiSongs() => _trackFeed(ApiEndpoints.hindiSongs);
  Future<List<Track>> englishSongs() => _trackFeed(ApiEndpoints.englishSongs);

  Future<List<Track>> _trackFeed(String path) async {
    try {
      final list = await _api.getList(path);
      return list.map(Track.fromJson).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<Playlist>> featuredPlaylists() async {
    try {
      final list = await _api.getList(ApiEndpoints.featuredPlaylists);
      return list.map(Playlist.fromJson).toList();
    } catch (_) {
      return const [];
    }
  }
}
