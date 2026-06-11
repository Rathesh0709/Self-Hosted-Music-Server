import '../models/track.dart';
import '../services/api/api_client.dart';

/// Account-level "recently played" history, stored server-side so it is
/// universal across devices and survives on web (where local storage is
/// unreliable). Both calls require auth; the [ApiClient] attaches the token.
class HistoryRepository {
  HistoryRepository(this._api);
  final ApiClient _api;

  /// Most-recent-first list for the signed-in account. Empty on any failure
  /// (offline / signed-out) so callers can fall back to the local cache.
  Future<List<Track>> fetch() async {
    try {
      final list = await _api.getList('/api/history');
      return list.map(Track.fromJson).toList();
    } catch (_) {
      return const [];
    }
  }

  /// Records [track] as played for the account. Best-effort (fire-and-forget).
  Future<void> add(Track track) async {
    try {
      await _api.postMap('/api/history', body: track.toJson());
    } catch (_) {
      /* best effort — the local cache still holds it */
    }
  }
}
