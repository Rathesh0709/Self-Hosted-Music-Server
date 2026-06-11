import 'track.dart';

enum DownloadStatus { queued, downloading, completed, failed, paused }

/// Persisted (in Hive) representation of an offline download.
///
/// Stored as a plain JSON map so no Hive TypeAdapter / codegen is required.
class DownloadItem {
  DownloadItem({
    required this.track,
    required this.filePath,
    this.status = DownloadStatus.queued,
    this.progress = 0,
    this.totalBytes = 0,
    this.downloadedBytes = 0,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);

  final Track track;
  final String filePath;
  DownloadStatus status;
  double progress; // 0..1
  int totalBytes;
  int downloadedBytes;
  final DateTime createdAt;

  String get id => track.id;
  bool get isComplete => status == DownloadStatus.completed;

  Map<String, dynamic> toMap() => {
        'track': track.toJson(),
        'filePath': filePath,
        'status': status.name,
        'progress': progress,
        'totalBytes': totalBytes,
        'downloadedBytes': downloadedBytes,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  factory DownloadItem.fromMap(Map<dynamic, dynamic> map) {
    return DownloadItem(
      track: Track.fromJson(
          (map['track'] as Map).cast<String, dynamic>()),
      filePath: map['filePath']?.toString() ?? '',
      status: DownloadStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => DownloadStatus.queued,
      ),
      progress: (map['progress'] as num?)?.toDouble() ?? 0,
      totalBytes: (map['totalBytes'] as num?)?.toInt() ?? 0,
      downloadedBytes: (map['downloadedBytes'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
          (map['createdAt'] as num?)?.toInt() ?? 0),
    );
  }

  DownloadItem copyWith({
    DownloadStatus? status,
    double? progress,
    int? totalBytes,
    int? downloadedBytes,
  }) =>
      DownloadItem(
        track: track,
        filePath: filePath,
        status: status ?? this.status,
        progress: progress ?? this.progress,
        totalBytes: totalBytes ?? this.totalBytes,
        downloadedBytes: downloadedBytes ?? this.downloadedBytes,
        createdAt: createdAt,
      );
}
