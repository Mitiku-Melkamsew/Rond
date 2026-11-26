import 'package:flutter_test/flutter_test.dart';
import 'package:rond/features/schedule/domain/entities/overlap.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';

void main() {
  const checker = OverlapChecker();
  final base = DateTime.utc(2026, 11, 25, 2);

  Shift shift(
    String id,
    String placeId,
    int startH,
    int endH,
    List<String> guards,
  ) => Shift(
    id: id,
    placeId: placeId,
    start: base.add(Duration(hours: startH)),
    end: base.add(Duration(hours: endH)),
    source: ShiftSource.manual,
    guardIds: guards,
  );

  group('OverlapChecker', () {
    test(
      'SHF-9 detects double bookings across places and ignores adjacent shifts',
      () {
        final market = shift('s1', 'market', 0, 2, ['dawit']);
        final north = shift('s2', 'north', 1, 3, ['dawit']);
        final adjacent = shift('s3', 'south', 2, 4, ['dawit']);

        expect(checker.doubleBookings([market, north, adjacent], 'dawit'), [
          Overlap(market, north),
          Overlap(north, adjacent),
        ]);
        expect(checker.doubleBookings([market, adjacent], 'dawit'), isEmpty);
      },
    );

    test('SHF-9 conflictsWith ignores the edited shift id', () {
      final s1 = shift('s1', 'market', 0, 2, ['dawit']);
      final s2 = shift('s2', 'north', 1, 3, ['dawit']);

      expect(
        checker.conflictsWith(
          allShifts: [s1, s2],
          guardId: 'dawit',
          start: s1.start,
          end: s1.end,
          ignoreShiftId: 's1',
        ),
        [s2],
      );
    });
  });
}
