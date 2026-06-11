import 'package:flutter_test/flutter_test.dart';

import 'package:music_stream/core/utils/formatters.dart';

void main() {
  test('Formatters.duration formats m:ss and h:mm:ss', () {
    expect(Formatters.duration(const Duration(seconds: 65)), '1:05');
    expect(
      Formatters.duration(const Duration(hours: 1, minutes: 2, seconds: 3)),
      '1:02:03',
    );
    expect(Formatters.duration(null), '0:00');
  });

  test('Formatters.compactNumber abbreviates large values', () {
    expect(Formatters.compactNumber(950), '950');
    expect(Formatters.compactNumber(1500), '1.5K');
    expect(Formatters.compactNumber(2400000), '2.4M');
  });

  test('Formatters.greeting returns a non-empty greeting', () {
    expect(Formatters.greeting(DateTime(2026, 1, 1, 9)), isNotEmpty);
  });
}
