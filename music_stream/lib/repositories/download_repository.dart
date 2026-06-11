import '../models/download_item.dart';
import '../models/track.dart';
import '../services/download/download_service.dart';
import '../services/storage/hive_service.dart';

/// Bridges the [DownloadService] (network/file IO) and [HiveService]
/// (persistence) behind a clean API for providers.
class DownloadRepository {
  DownloadRepository(this._service);
  final DownloadService _service;

  List<DownloadItem> all() => HiveService.instance.allDownloads;

  DownloadItem? get(String id) => HiveService.instance.getDownload(id);

  bool isDownloaded(String id) => get(id)?.isComplete ?? false;

  Future<DownloadItem> download(
    Track track, {
    required void Function(DownloadItem) onUpdate,
  }) =>
      _service.download(track, onUpdate: onUpdate);

  void cancel(String id) => _service.cancel(id);

  Future<void> delete(DownloadItem item) => _service.deleteFile(item);

  Future<int> storageUsed() => _service.storageUsed();
}
