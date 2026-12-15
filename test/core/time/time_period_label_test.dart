import 'package:flutter_test/flutter_test.dart';
import 'package:rond/core/time/time_formatter.dart';

void main() {
  final nineTonight = DateTime(2026, 12, 9, 21);

  setUp(
    () => TimeFormatter.configure(
      ethiopianClock: false,
      ethiopianCalendar: false,
    ),
  );

  tearDown(
    () => TimeFormatter.configure(
      ethiopianClock: false,
      ethiopianCalendar: false,
    ),
  );

  test('NFR-USE-2 Ethiopian clock keeps the period word by default', () {
    TimeFormatter.configure(ethiopianClock: true, ethiopianCalendar: false);
    expect(TimeFormatter.time(nineTonight), '3:00 Evening');
  });

  test('NFR-USE-2 showPeriod: false shows just the Ethiopian hour', () {
    TimeFormatter.configure(ethiopianClock: true, ethiopianCalendar: false);
    expect(TimeFormatter.time(nineTonight, showPeriod: false), '3:00');
    expect(
      TimeFormatter.range(
        nineTonight,
        nineTonight.add(const Duration(hours: 2)),
        showPeriod: false,
      ),
      '3:00 – 5:00',
    );
  });

  test('NFR-USE-2 standard clock always keeps AM/PM', () {
    expect(TimeFormatter.time(nineTonight, showPeriod: false), '9:00 PM');
    expect(TimeFormatter.standardTime(nineTonight), '9:00 PM');
  });

  test('NFR-USE-2 standardTime ignores the Ethiopian clock setting', () {
    TimeFormatter.configure(ethiopianClock: true, ethiopianCalendar: false);
    expect(TimeFormatter.standardTime(nineTonight), '9:00 PM');
  });
}
