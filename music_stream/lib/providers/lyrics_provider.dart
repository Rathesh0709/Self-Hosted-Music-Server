import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/lyrics_result.dart';
import '../models/track.dart';
import '../services/api/api_endpoints.dart';
import 'core_providers.dart';

/// Lyrics source: JioSaavn (fast plain) or lrclib (slower, time-synced).
enum LyricsSource { jiosaavn, lrclib }

/// Args for [lyricsProvider] — a track + which provider to fetch from, so the
/// two lyric tabs ("Lyrics" / "Synced") load independently.
class LyricsRequest {
  const LyricsRequest(this.track, this.source);
  final Track track;
  final LyricsSource source;

  @override
  bool operator ==(Object other) =>
      other is LyricsRequest &&
      other.track.id == track.id &&
      other.source == source;

  @override
  int get hashCode => Object.hash(track.id, source);
}

/// Lyrics for a track from a specific source, via `GET /api/lyrics?source=`.
///
/// JioSaavn is fast (~0.5s); lrclib is slow but adds synced lyrics, so we allow
/// up to ~22s before giving up. Returns null when nothing is found.
final lyricsProvider = FutureProvider.autoDispose
    .family<LyricsResult?, LyricsRequest>((ref, req) async {
  final track = req.track;
  if (track.id.isEmpty && track.title.isEmpty) return null;
  final isSynced = req.source == LyricsSource.lrclib;
  try {
    final map = await ref.read(apiClientProvider).getMap(
      ApiEndpoints.lyrics,
      receiveTimeout: Duration(seconds: isSynced ? 22 : 12),
      query: {
        'source': isSynced ? 'lrclib' : 'jiosaavn',
        if (track.id.isNotEmpty) 'id': track.id,
        if (track.artistName.isNotEmpty) 'artist': track.artistName,
        if (track.title.isNotEmpty) 'title': track.title,
        if (track.albumName.isNotEmpty) 'album': track.albumName,
        if (track.duration > Duration.zero)
          'duration': track.duration.inSeconds,
      },
    );
    final result = LyricsResult.fromJson(map);
    return result.isEmpty ? null : result;
  } catch (_) {
    return null;
  }
});
