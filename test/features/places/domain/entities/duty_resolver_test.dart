import 'package:flutter_test/flutter_test.dart';
import 'package:rond/features/places/domain/entities/duty_resolver.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';

void main() {
  const resolver = DutyResolver();
  final start = DateTime.utc(2026, 11, 23, 2);

  Shift shift(String id, DateTime shiftStart, DateTime shiftEnd) => Shift(
    id: id,
    placeId: 'place',
    start: shiftStart,
    end: shiftEnd,
    source: ShiftSource.generated,
    guardIds: const [],
  );

  group('DutyResolver', () {
    test('DUT-1 includes shift start and excludes shift end', () {
      final current = shift(
        'current',
        start,
        start.add(const Duration(hours: 2)),
      );

      expect(resolver.onDuty([current], start), [current]);
      expect(resolver.onDuty([current], current.end), isEmpty);
    });

    test('DUT-1 returns every shift that overlaps the current time', () {
      final first = shift('first', start, start.add(const Duration(hours: 2)));
      final overlapping = shift(
        'overlapping',
        start.add(const Duration(hours: 1)),
        start.add(const Duration(hours: 3)),
      );

      expect(
        resolver.onDuty([
          first,
          overlapping,
        ], start.add(const Duration(hours: 1))),
        [first, overlapping],
      );
    });
  });
}
