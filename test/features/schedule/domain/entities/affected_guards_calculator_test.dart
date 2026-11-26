import 'package:flutter_test/flutter_test.dart';
import 'package:rond/features/schedule/domain/entities/affected_guard.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';

void main() {
  const calc = AffectedGuardsCalculator();
  final now = DateTime.utc(2026, 11, 25, 10);

  Shift shift(String id, DateTime start, DateTime end, List<String> guards) =>
      Shift(
        id: id,
        placeId: 'p1',
        start: start,
        end: end,
        source: ShiftSource.manual,
        guardIds: guards,
      );

  group('AffectedGuardsCalculator', () {
    test(
      'AFF-1..3 reports added and removed guards on upcoming shifts only',
      () {
        final pastBefore = shift(
          'past',
          now.subtract(const Duration(hours: 4)),
          now.subtract(const Duration(hours: 2)),
          ['A'],
        );
        final pastAfter = shift(
          'past',
          now.subtract(const Duration(hours: 4)),
          now.subtract(const Duration(hours: 2)),
          ['B'],
        );

        final futureBefore = shift(
          'fut',
          now.add(const Duration(hours: 2)),
          now.add(const Duration(hours: 4)),
          ['X', 'Z'],
        );
        final futureAfter = shift(
          'fut',
          now.add(const Duration(hours: 2)),
          now.add(const Duration(hours: 4)),
          ['Y', 'Z'],
        );

        expect(
          calc.compute(
            [pastBefore, futureBefore],
            [pastAfter, futureAfter],
            now,
          ),
          [
            const AffectedGuard(
              userId: 'Y',
              shiftId: 'fut',
              change: AffectedChange.added,
            ),
            const AffectedGuard(
              userId: 'X',
              shiftId: 'fut',
              change: AffectedChange.removed,
            ),
          ],
        );
      },
    );
  });
}
