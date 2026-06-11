import '../../core/constants/app_constants.dart';

/// Centralized backend endpoint builders.
///
/// Backend contract:
///   GET /search?q=
///   GET /artist/:id
///   GET /album/:id
///   GET /torrent/search?q=
///   GET /stream/:infoHash/:fileIdx
class ApiEndpoints {
  ApiEndpoints._();

  static const String search = '/search';
  static const String torrentSearch = '/torrent/search';
  static const String related = '/api/related';
  static const String lyrics = '/api/lyrics';

  static String artist(String id) => '/artist/$id';
  static String album(String id) => '/album/$id';

  static String stream(String infoHash, int fileIdx) =>
      '/stream/$infoHash/$fileIdx';

  /// Absolute stream URL (just_audio needs a fully-qualified URI).
  static String streamUrl(String infoHash, int fileIdx) =>
      '${AppConstants.baseUrl}${stream(infoHash, fileIdx)}';

  // Discovery endpoints. These are optional on the backend; the repositories
  // degrade gracefully (returning empty lists) if they 404.
  static const String home = '/home';
  static const String trendingArtists = '/trending/artists';
  static const String popularAlbums = '/popular/albums';
  static const String newReleases = '/new-releases';
  static const String recommended = '/recommended';
  static const String hindiSongs = '/songs/hindi';
  static const String englishSongs = '/songs/english';
  static const String featuredPlaylists = '/playlists/featured';
  static const String podcastsHome = '/podcasts';

  static String podcast(String id) => '/podcast/$id';
  static const String trendingSearches = '/search/trending';
}
