import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/track.dart';
import '../../../providers/core_providers.dart';
import '../../../services/api/api_client.dart';

/// Result of importing a playlist from an external platform.
class PlaylistImportResult {
  const PlaylistImportResult({
    required this.name,
    required this.tracks,
    required this.matched,
    required this.total,
  });

  final String name;
  final List<Track> tracks;

  /// How many tracks were matched to a JioSaavn stream (the rest play via the
  /// yt-dlp fallback at play time).
  final int matched;
  final int total;

  factory PlaylistImportResult.fromJson(Map<String, dynamic> json) {
    final raw = json['tracks'];
    final tracks = (raw is List)
        ? raw
            .whereType<Map>()
            .map((e) => Track.fromJson(e.cast<String, dynamic>()))
            .toList()
        : <Track>[];
    return PlaylistImportResult(
      name: (json['name'] ?? json['title'] ?? 'Imported Playlist').toString(),
      tracks: tracks,
      matched: (json['matched'] as num?)?.toInt() ?? tracks.length,
      total: (json['total'] as num?)?.toInt() ?? tracks.length,
    );
  }
}

/// Imports playlists from Spotify / YouTube Music via the backend.
class PlaylistImportService {
  PlaylistImportService(this._client);

  final ApiClient _client;

  // Imports can be slow (paging Spotify, running yt-dlp), so give them room.
  static const Duration _timeout = Duration(seconds: 120);

  Future<PlaylistImportResult> importFromSpotify(String url) async {
    final data = await _client.raw.post(
      '/api/import/spotify',
      data: {'url': url},
      options: _opts(),
    );
    return PlaylistImportResult.fromJson(_asMap(data.data));
  }

  Future<PlaylistImportResult> importFromYTMusic(String url) async {
    final data = await _client.raw.post(
      '/api/import/ytmusic',
      data: {'url': url},
      options: _opts(),
    );
    return PlaylistImportResult.fromJson(_asMap(data.data));
  }

  Options _opts() => Options(receiveTimeout: _timeout, sendTimeout: _timeout);

  Map<String, dynamic> _asMap(dynamic data) =>
      data is Map ? data.cast<String, dynamic>() : <String, dynamic>{};
}

final playlistImportServiceProvider = Provider<PlaylistImportService>(
    (ref) => PlaylistImportService(ref.watch(apiClientProvider)));
