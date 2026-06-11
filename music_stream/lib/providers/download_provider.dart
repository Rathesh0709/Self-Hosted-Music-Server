import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/download_item.dart';
import '../models/track.dart';
import 'core_providers.dart';

final downloadProvider =
    StateNotifierProvider<DownloadController, List<DownloadItem>>((ref) {
  return DownloadController(ref);
});

class DownloadController extends StateNotifier<List<DownloadItem>> {
  DownloadController(this._ref)
      : super(_ref.read(downloadRepositoryProvider).all());

  final Ref _ref;

  bool isDownloaded(String id) =>
      _ref.read(downloadRepositoryProvider).isDownloaded(id);

  DownloadItem? status(String id) {
    try {
      return state.firstWhere((d) => d.id == id);
    } catch (_) {
      return null;
    }
  }

  void _upsert(DownloadItem item) {
    final next = [...state];
    final idx = next.indexWhere((d) => d.id == item.id);
    if (idx >= 0) {
      next[idx] = item;
    } else {
      next.insert(0, item);
    }
    state = next;
  }

  Future<void> downloadTrack(Track track) async {
    final repo = _ref.read(downloadRepositoryProvider);
    if (repo.isDownloaded(track.id)) return;
    await repo.download(track, onUpdate: _upsert);
  }

  /// Queue an entire album / playlist for download (sequential).
  Future<void> downloadAll(List<Track> tracks) async {
    for (final t in tracks) {
      await downloadTrack(t);
    }
  }

  void cancel(String id) {
    _ref.read(downloadRepositoryProvider).cancel(id);
    final item = status(id);
    if (item != null) {
      _upsert(item.copyWith(status: DownloadStatus.paused));
    }
  }

  Future<void> delete(DownloadItem item) async {
    await _ref.read(downloadRepositoryProvider).delete(item);
    state = state.where((d) => d.id != item.id).toList();
  }

  List<DownloadItem> get completed =>
      state.where((d) => d.isComplete).toList();

  List<DownloadItem> get active => state
      .where((d) =>
          d.status == DownloadStatus.downloading ||
          d.status == DownloadStatus.queued)
      .toList();
}

/// Total bytes used by completed downloads.
final storageUsedProvider = FutureProvider<int>((ref) async {
  ref.watch(downloadProvider); // recompute when downloads change
  return ref.watch(downloadRepositoryProvider).storageUsed();
});
