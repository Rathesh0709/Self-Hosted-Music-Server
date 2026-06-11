/// Helpers for tolerant JSON parsing — the backend may send numbers as strings,
/// durations in seconds or ms, and image keys under different names.
class JsonUtils {
  JsonUtils._();

  static String str(dynamic v, [String fallback = '']) =>
      v == null ? fallback : v.toString();

  static int? intOrNull(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  static int intVal(dynamic v, [int fallback = 0]) =>
      intOrNull(v) ?? fallback;

  static num? numOrNull(dynamic v) {
    if (v == null) return null;
    if (v is num) return v;
    return num.tryParse(v.toString());
  }

  static bool boolVal(dynamic v, [bool fallback = false]) {
    if (v == null) return fallback;
    if (v is bool) return v;
    final s = v.toString().toLowerCase();
    return s == 'true' || s == '1' || s == 'yes';
  }

  /// Picks the first non-empty image-like field.
  static String pickImage(Map<String, dynamic> json) {
    for (final key in ['image', 'cover', 'artwork', 'thumbnail', 'picture']) {
      final v = json[key];
      if (v is String && v.isNotEmpty) return v;
      if (v is List && v.isNotEmpty) {
        final last = v.last;
        if (last is Map && last['url'] != null) return last['url'].toString();
        if (last is String) return last;
      }
    }
    return '';
  }

  /// Strips HTML tags/entities from RSS-style descriptions, preserving line
  /// breaks (block tags -> newlines). Feeds often embed `<p>`, `<a>`, `<strong>`.
  static String stripHtml(dynamic v) {
    var s = v == null ? '' : v.toString();
    if (s.isEmpty) return '';
    s = s
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</(p|div|li|h[1-6])>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]+>'), '');
    s = s
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('&#039;', "'")
        .replaceAll(RegExp(r'&#(\d+);'), '');
    return s
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  static List<Map<String, dynamic>> listOfMaps(dynamic v) {
    if (v is List) {
      return v
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
    }
    return const [];
  }
}
