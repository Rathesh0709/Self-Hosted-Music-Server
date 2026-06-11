/// Small formatting helpers used throughout the UI.
class Formatters {
  Formatters._();

  /// `Duration` -> `m:ss` or `h:mm:ss`.
  static String duration(Duration? d) {
    if (d == null) return '0:00';
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    final seconds = d.inSeconds.remainder(60);
    final ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      final mm = minutes.toString().padLeft(2, '0');
      return '$hours:$mm:$ss';
    }
    return '$minutes:$ss';
  }

  /// Milliseconds -> readable duration.
  static String fromMillis(int? ms) =>
      duration(ms == null ? null : Duration(milliseconds: ms));

  /// Compact listener / play counts: 1200 -> 1.2K, 3_400_000 -> 3.4M.
  static String compactNumber(num? value) {
    if (value == null) return '0';
    if (value < 1000) return value.toStringAsFixed(0);
    if (value < 1000000) return '${(value / 1000).toStringAsFixed(1)}K';
    if (value < 1000000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    }
    return '${(value / 1000000000).toStringAsFixed(1)}B';
  }

  /// Bytes -> human readable file size.
  static String fileSize(int? bytes) {
    if (bytes == null || bytes <= 0) return '0 B';
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    var size = bytes.toDouble();
    var unit = 0;
    while (size >= 1024 && unit < units.length - 1) {
      size /= 1024;
      unit++;
    }
    return '${size.toStringAsFixed(unit == 0 ? 0 : 1)} ${units[unit]}';
  }

  /// Time-of-day greeting for the Home header.
  static String greeting([DateTime? now]) {
    final hour = (now ?? DateTime.now()).hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }
}
