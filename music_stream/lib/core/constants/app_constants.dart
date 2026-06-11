/// Global, compile-time constants for Aura Music.
class AppConstants {
  AppConstants._();

  static const String appName = 'Aura Music';

  // ---------------------------------------------------------------------------
  // Backend configuration.
  //
  // Point this at your server. Endpoints exposed by the backend:
  //   GET /search?q=
  //   GET /artist/:id
  //   GET /album/:id
  //   GET /torrent/search?q=
  //   GET /stream/:infoHash/:fileIdx
  // ---------------------------------------------------------------------------
  static const String baseUrl = String.fromEnvironment(
    'AURA_API',
    defaultValue: 'https://music.rathesh.dev',
  );

  /// Always-on Wake-on-LAN agent. Called when the backend PC is unreachable
  /// (asleep) and the user tries to stream or download — it sends the magic
  /// packet that wakes the server machine.
  static const String wakeUrl = String.fromEnvironment(
    'AURA_WAKE',
    defaultValue: 'https://wol.rathesh.dev/wake',
  );

  /// Lightweight liveness endpoint on the backend, polled after a wake.
  static String get healthUrl => '$baseUrl/health';

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 60);

  // Hive box names
  static const String boxDownloads = 'downloads_box';
  static const String boxFavorites = 'favorites_box';
  static const String boxRecentlyPlayed = 'recently_played_box';
  static const String boxRecentSearches = 'recent_searches_box';
  static const String boxSettings = 'settings_box';
  static const String boxFollowedPodcasts = 'followed_podcasts_box';
  static const String boxAuth = 'auth_box';
  static const String boxPlaylists = 'playlists_box';
  static const String boxLocalTracks = 'local_tracks_box';
  static const String boxSavedPlaylists = 'saved_playlists_box';
  static const String boxPlaybackPositions = 'playback_positions_box';
  static const String boxSavedAlbums = 'saved_albums_box';

  // Auth keys (within boxAuth)
  static const String keyAuthToken = 'token';
  static const String keyAuthUser = 'user';

  // Settings keys
  static const String keyPlaybackSpeed = 'playback_speed';
  static const String keyAudioQuality = 'audio_quality';
  static const String keyRememberMe = 'remember_me';
  static const String keyLastSession = 'last_session';

  static const int maxRecentSearches = 12;
  static const int maxRecentlyPlayed = 30;

  // Audio service IDs
  static const String audioNotificationChannelId =
      'com.aura.music.channel.audio';
  static const String audioNotificationChannelName = 'Aura Music playback';
}
