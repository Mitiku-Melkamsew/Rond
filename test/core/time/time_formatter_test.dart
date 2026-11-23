import 'package:flutter_test/flutter_test.dart';
import 'package:rond/core/time/time_formatter.dart';

void main() {
  group('TimeFormatter', () {
    test('NFR-USE-2 formats midnight and noon as 12-hour times', () {
      expect(TimeFormatter.time(DateTime(2026, 11, 23)), '12:00 AM');
      expect(TimeFormatter.time(DateTime(2026, 11, 23, 12)), '12:00 PM');
    });

    test('NFR-USE-2 includes minutes and the AM/PM marker', () {
      expect(TimeFormatter.time(DateTime(2026, 11, 23, 5, 7)), '5:07 AM');
      expect(TimeFormatter.time(DateTime(2026, 11, 23, 17, 7)), '5:07 PM');
    });
  });
}
