import 'lyric_line.dart';

/// Result of `GET /api/lyrics` — plain text plus optional time-synced lines.
class LyricsResult {
  const LyricsResult({this.plain, this.snippet, this.synced});

  final String? plain;
  final String? snippet;
  final List<LyricLine>? synced;

  bool get hasSynced => synced != null && synced!.isNotEmpty;
  bool get hasPlain => (plain ?? '').trim().isNotEmpty;
  bool get isEmpty => !hasSynced && !hasPlain;

  factory LyricsResult.fromJson(Map<String, dynamic> json) {
    final syncedRaw = json['synced'];
    final synced = (syncedRaw is List)
        ? syncedRaw
            .whereType<Map>()
            .map((e) => LyricLine.fromJson(e.cast<String, dynamic>()))
            .toList()
        : null;
    return LyricsResult(
      plain: json['plain']?.toString(),
      snippet: json['snippet']?.toString(),
      synced: (synced != null && synced.isNotEmpty) ? synced : null,
    );
  }
}
