import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../models/download_item.dart';
import '../../models/track.dart';
import '../../services/api/api_endpoints.dart';
import '../../services/api/wake_service.dart';
import '../../services/storage/hive_service.dart';

typedef ProgressCallback2 = void Function(DownloadItem item);

/// Handles writing remote streams to local files for offline playback.
///
/// Persists [DownloadItem] state to Hive as it progresses so the download
/// manager survives restarts.
class DownloadService {
  DownloadService({Dio? dio}) : _dio = dio ?? Dio();

  final Dio _dio;
  final Map<String, CancelToken> _tokens = {};

  Future<Directory> _downloadsDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, 'aura_downloads'));
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  String _resolveUrl(Track track) {
    if (track.streamUrl != null && track.streamUrl!.isNotEmpty) {
      return track.streamUrl!;
    }
    if (track.infoHash != null && track.fileIdx != null) {
      return ApiEndpoints.streamUrl(track.infoHash!, track.fileIdx!);
    }
    throw ArgumentError('Track ${track.id} has no downloadable source.');
  }

  bool isActive(String id) => _tokens.containsKey(id);

  /// Downloads [track], reporting progress via [onUpdate]. Returns the final
  /// [DownloadItem] (completed or failed).
  Future<DownloadItem> download(
    Track track, {
    required ProgressCallback2 onUpdate,
  }) async {
    final dir = await _downloadsDir();
    final ext = track.isPodcast ? 'mp3' : 'm4a';
    final filePath = p.join(dir.path, '${track.id}.$ext');

    var item = DownloadItem(
      track: track,
      filePath: filePath,
      status: DownloadStatus.downloading,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
          DateTime.now().millisecondsSinceEpoch),
    );
    await HiveService.instance.putDownload(item);
    onUpdate(item);

    final token = CancelToken();
    _tokens[track.id] = token;

    final url = _resolveUrl(track);
    Future<void> runDownload() => _dio.download(
          url,
          filePath,
          cancelToken: token,
          onReceiveProgress: (received, total) {
            item = item.copyWith(
              progress: total > 0 ? received / total : 0,
              downloadedBytes: received,
              totalBytes: total > 0 ? total : item.totalBytes,
              status: DownloadStatus.downloading,
            );
            HiveService.instance.putDownload(item);
            onUpdate(item);
          },
        );

    try {
      try {
        await runDownload();
      } on DioException catch (e) {
        // Backend likely asleep — wake it and retry once before giving up.
        if (_isConnectionError(e) && await WakeService.instance.wakeIfBackend(url)) {
          await runDownload();
        } else {
          rethrow;
        }
      }
      item = item.copyWith(status: DownloadStatus.completed, progress: 1);
    } on DioException catch (e) {
      item = item.copyWith(
        status: e.type == DioExceptionType.cancel
            ? DownloadStatus.paused
            : DownloadStatus.failed,
      );
    } catch (_) {
      item = item.copyWith(status: DownloadStatus.failed);
    } finally {
      _tokens.remove(track.id);
      await HiveService.instance.putDownload(item);
      onUpdate(item);
    }
    return item;
  }

  bool _isConnectionError(DioException e) =>
      e.type == DioExceptionType.connectionError ||
      e.type == DioExceptionType.connectionTimeout ||
      e.type == DioExceptionType.receiveTimeout ||
      e.type == DioExceptionType.sendTimeout;

  void cancel(String id) {
    _tokens[id]?.cancel('cancelled');
    _tokens.remove(id);
  }

  Future<void> deleteFile(DownloadItem item) async {
    cancel(item.id);
    final file = File(item.filePath);
    if (file.existsSync()) {
      try {
        await file.delete();
      } catch (_) {}
    }
    await HiveService.instance.deleteDownload(item.id);
  }

  /// Total bytes used by completed downloads.
  Future<int> storageUsed() async {
    var total = 0;
    for (final item in HiveService.instance.allDownloads) {
      final f = File(item.filePath);
      if (f.existsSync()) total += await f.length();
    }
    return total;
  }
}
