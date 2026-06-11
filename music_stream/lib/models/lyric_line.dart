import '../../core/utils/json_utils.dart';

/// One time-synced lyric line: [time] is the start offset in seconds.
class LyricLine {
  const LyricLine({required this.time, required this.text});

  final double time;
  final String text;

  factory LyricLine.fromJson(Map<String, dynamic> json) => LyricLine(
        time: (JsonUtils.numOrNull(json['time']) ?? 0).toDouble(),
        text: JsonUtils.str(json['text']),
      );
}
