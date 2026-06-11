import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

import '../../core/constants/app_constants.dart';
import '../../models/album.dart';
import '../../models/download_item.dart';
import '../../models/playlist.dart';
import '../../models/track.dart';

/// Single entry-point for all local persistence (Hive).
///
/// Stores everything as JSON-compatible maps/strings to avoid generated
/// TypeAdapters — keeping the project runnable without build_runner.
class HiveService {
  HiveService._();
  static final HiveService instance = HiveService._();

  late Box _downloads;
  late Box _favorites;
  late Box _recentlyPlayed;
  late Box<String> _recentSearches;
  late Box _settings;
  late Box _followedPodcasts;
  late Box _auth;
  late Box _playlists;
  late Box _localTracks;
  late Box _savedAlbums;
  late Box _savedPlaylists;
  late Box _playbackPositions;

  Future<void> init() async {
    await Hive.initFlutter('aura_music');
    _downloads = await Hive.openBox(AppConstants.boxDownloads);
    _favorites = await Hive.openBox(AppConstants.boxFavorites);
    _recentlyPlayed = await Hive.openBox(AppConstants.boxRecentlyPlayed);
    _recentSearches =
        await Hive.openBox<String>(AppConstants.boxRecentSearches);
    _settings = await Hive.openBox(AppConstants.boxSettings);
    _followedPodcasts =
        await Hive.openBox(AppConstants.boxFollowedPodcasts);
    _auth = await Hive.openBox(AppConstants.boxAuth);
    _playlists = await Hive.openBox(AppConstants.boxPlaylists);
    _localTracks = await Hive.openBox(AppConstants.boxLocalTracks);
    _savedAlbums = await Hive.openBox(AppConstants.boxSavedAlbums);
    _savedPlaylists = await Hive.openBox(AppConstants.boxSavedPlaylists);
    _playbackPositions = await Hive.openBox(AppConstants.boxPlaybackPositions);
  }

  // ---------------------------------------------------------------------------
  // Downloads
  // ---------------------------------------------------------------------------
  Box get downloadsBox => _downloads;

  Future<void> putDownload(DownloadItem item) =>
      _downloads.put(item.id, item.toMap());

  DownloadItem? getDownload(String id) {
    final raw = _downloads.get(id);
    if (raw is Map) return DownloadItem.fromMap(raw);
    return null;
  }

  List<DownloadItem> get allDownloads => _downloads.values
      .whereType<Map>()
      .map(DownloadItem.fromMap)
      .toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Future<void> deleteDownload(String id) => _downloads.delete(id);

  // ---------------------------------------------------------------------------
  // Favorites
  // ---------------------------------------------------------------------------
  Box get favoritesBox => _favorites;

  bool isFavorite(String id) => _favorites.containsKey(id);

  Future<void> toggleFavorite(Track track) async {
    if (isFavorite(track.id)) {
      await _favorites.delete(track.id);
    } else {
      await _favorites.put(track.id, jsonEncode(track.toJson()));
    }
  }

  List<Track> get favorites => _favorites.values
      .whereType<String>()
      .map((s) => Track.fromJson(jsonDecode(s) as Map<String, dynamic>))
      .toList();

  // ---------------------------------------------------------------------------
  // Recently played
  // ---------------------------------------------------------------------------
  Box get recentlyPlayedBox => _recentlyPlayed;

  Future<void> addRecentlyPlayed(Track track) async {
    await _recentlyPlayed.delete(track.id); // move-to-front
    await _recentlyPlayed.put(track.id, jsonEncode(track.toJson()));
    final keys = _recentlyPlayed.keys.toList();
    while (keys.length > AppConstants.maxRecentlyPlayed) {
      _recentlyPlayed.delete(keys.removeAt(0));
    }
  }

  List<Track> get recentlyPlayed => _recentlyPlayed.values
      .whereType<String>()
      .map((s) => Track.fromJson(jsonDecode(s) as Map<String, dynamic>))
      .toList()
      .reversed
      .toList();

  // ---------------------------------------------------------------------------
  // Recent searches
  // ---------------------------------------------------------------------------
  Box<String> get recentSearchesBox => _recentSearches;

  Future<void> addRecentSearch(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    final existing = _recentSearches.values.toList()..remove(q);
    existing.insert(0, q);
    await _recentSearches.clear();
    await _recentSearches
        .addAll(existing.take(AppConstants.maxRecentSearches));
  }

  List<String> get recentSearches => _recentSearches.values.toList();

  Future<void> clearRecentSearches() => _recentSearches.clear();

  // ---------------------------------------------------------------------------
  // Followed podcasts
  // ---------------------------------------------------------------------------
  Box get followedPodcastsBox => _followedPodcasts;

  bool isFollowing(String podcastId) =>
      _followedPodcasts.containsKey(podcastId);

  Future<void> toggleFollow(String podcastId, Map<String, dynamic> data) async {
    if (isFollowing(podcastId)) {
      await _followedPodcasts.delete(podcastId);
    } else {
      await _followedPodcasts.put(podcastId, jsonEncode(data));
    }
  }

  // ---------------------------------------------------------------------------
  // Auth (token + cached user)
  // ---------------------------------------------------------------------------
  String? get authToken => _auth.get(AppConstants.keyAuthToken) as String?;

  Map<String, dynamic>? get authUser {
    final raw = _auth.get(AppConstants.keyAuthUser);
    if (raw is String && raw.isNotEmpty) {
      return jsonDecode(raw) as Map<String, dynamic>;
    }
    return null;
  }

  Future<void> saveAuth(String token, Map<String, dynamic> user) async {
    await _auth.put(AppConstants.keyAuthToken, token);
    await _auth.put(AppConstants.keyAuthUser, jsonEncode(user));
  }

  Future<void> clearAuth() async {
    await _auth.delete(AppConstants.keyAuthToken);
    await _auth.delete(AppConstants.keyAuthUser);
  }

  /// Whether to persist the session across app launches (default true).
  bool get rememberMe =>
      _settings.get(AppConstants.keyRememberMe, defaultValue: true) as bool;

  Future<void> setRememberMe(bool value) =>
      _settings.put(AppConstants.keyRememberMe, value);

  // ---------------------------------------------------------------------------
  // Playlists (user-created, local)
  // ---------------------------------------------------------------------------
  List<Playlist> get allPlaylists => _playlists.values
      .whereType<String>()
      .map((s) => Playlist.fromJson(jsonDecode(s) as Map<String, dynamic>))
      .toList();

  Future<void> putPlaylist(Playlist playlist) async {
    final json = {
      'id': playlist.id,
      'title': playlist.title,
      'description': playlist.description,
      'image': playlist.artwork,
      'curator': playlist.curator,
      'tracks': playlist.tracks.map((t) => t.toJson()).toList(),
    };
    await _playlists.put(playlist.id, jsonEncode(json));
  }

  Future<void> deletePlaylist(String id) => _playlists.delete(id);

  // ---------------------------------------------------------------------------
  // Saved albums (added to library as albums, not individual songs)
  // ---------------------------------------------------------------------------
  Box get savedAlbumsBox => _savedAlbums;

  bool isAlbumSaved(String id) => _savedAlbums.containsKey(id);

  Future<void> toggleSavedAlbum(Album album) async {
    if (isAlbumSaved(album.id)) {
      await _savedAlbums.delete(album.id);
    } else {
      await _savedAlbums.put(
        album.id,
        jsonEncode({
          'id': album.id,
          'title': album.title,
          'artist': album.artistName,
          'artistId': album.artistId,
          'image': album.artwork,
          'year': album.year,
          'trackCount': album.trackCount,
          'type': album.type,
        }),
      );
    }
  }

  List<Album> get savedAlbums => _savedAlbums.values
      .whereType<String>()
      .map((s) => Album.fromJson(jsonDecode(s) as Map<String, dynamic>))
      .toList();

  // ---------------------------------------------------------------------------
  // Saved playlists (added to library as playlists, kept with their tracks)
  // ---------------------------------------------------------------------------
  bool isPlaylistSaved(String id) => _savedPlaylists.containsKey(id);

  Future<void> toggleSavedPlaylist(Playlist playlist) async {
    if (isPlaylistSaved(playlist.id)) {
      await _savedPlaylists.delete(playlist.id);
    } else {
      await _savedPlaylists.put(
        playlist.id,
        jsonEncode({
          'id': playlist.id,
          'title': playlist.title,
          'description': playlist.description,
          'image': playlist.artwork,
          'curator': playlist.curator,
          'tracks': playlist.tracks.map((t) => t.toJson()).toList(),
        }),
      );
    }
  }

  List<Playlist> get savedPlaylists => _savedPlaylists.values
      .whereType<String>()
      .map((s) => Playlist.fromJson(jsonDecode(s) as Map<String, dynamic>))
      .toList();

  // ---------------------------------------------------------------------------
  // Imported local tracks
  // ---------------------------------------------------------------------------
  List<Track> get localTracks => _localTracks.values
      .whereType<String>()
      .map((s) => Track.fromJson(jsonDecode(s) as Map<String, dynamic>))
      .toList();

  Future<void> putLocalTrack(Track track) =>
      _localTracks.put(track.id, jsonEncode(track.toJson()));

  Future<void> deleteLocalTrack(String id) => _localTracks.delete(id);

  // ---------------------------------------------------------------------------
  // Playback positions (resume where you left off, per track/episode)
  // ---------------------------------------------------------------------------
  /// Persisted listen position for [trackId] in milliseconds, or 0 if none.
  int playbackPositionMs(String trackId) =>
      (_playbackPositions.get(trackId) as int?) ?? 0;

  Duration playbackPosition(String trackId) =>
      Duration(milliseconds: playbackPositionMs(trackId));

  /// Saves how far into [trackId] the user has listened. A near-complete
  /// position is cleared so a finished track restarts from the top next time.
  Future<void> savePlaybackPosition(
      String trackId, Duration position, Duration total) async {
    final pos = position.inMilliseconds;
    final dur = total.inMilliseconds;
    final finished = dur > 0 && pos >= dur - 5000;
    if (pos < 3000 || finished) {
      await _playbackPositions.delete(trackId);
    } else {
      await _playbackPositions.put(trackId, pos);
    }
  }

  Future<void> clearPlaybackPosition(String trackId) =>
      _playbackPositions.delete(trackId);

  // ---------------------------------------------------------------------------
  // Last session (restore the queue + position on relaunch)
  // ---------------------------------------------------------------------------
  Map<String, dynamic>? get lastSession {
    final raw = _settings.get(AppConstants.keyLastSession);
    if (raw is String && raw.isNotEmpty) {
      return jsonDecode(raw) as Map<String, dynamic>;
    }
    return null;
  }

  Future<void> saveLastSession(Map<String, dynamic> session) =>
      _settings.put(AppConstants.keyLastSession, jsonEncode(session));

  Future<void> clearLastSession() =>
      _settings.delete(AppConstants.keyLastSession);

  // ---------------------------------------------------------------------------
  // Settings
  // ---------------------------------------------------------------------------
  T getSetting<T>(String key, T fallback) =>
      (_settings.get(key) as T?) ?? fallback;

  Future<void> setSetting(String key, dynamic value) =>
      _settings.put(key, value);

  Future<void> clearCache() async {
    await _recentlyPlayed.clear();
    await _recentSearches.clear();
    await _playbackPositions.clear();
    await clearLastSession();
  }
}
