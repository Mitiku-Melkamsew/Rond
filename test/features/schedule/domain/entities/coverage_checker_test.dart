import 'package:flutter_test/flutter_test.dart';
import 'package:rond/features/schedule/domain/entities/time_range.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';

void main() {
  const checker = CoverageChecker();
  final t0 = DateTime.utc(2026, 11, 25, 0);
  DateTime at(int hours, [int minutes = 0]) =>
      t0.add(Duration(hours: hours, minutes: minutes));

  Shift shift(String id, DateTime start, DateTime end, List<String> guards) =>
      Shift(
        id: id,
        placeId: 'p1',
        start: start,
        end: end,
        source: ShiftSource.generated,
        guardIds: guards,
      );

  group('CoverageChecker', () {
    test('SHF-7 reports gaps from unstaffed shifts or shortened shifts', () {
      final window = TimeRange(at(5), at(7));
      final shortened = shift('s1', at(5), at(6, 30), ['g1']);
      final emptyShift = shift('s2', at(6, 30), at(7), const []);

      expect(checker.uncovered([shortened, emptyShift], [window]), [
        TimeRange(at(6, 30), at(7)),
      ]);
    });

    test('SHF-7 overlapping covered shifts report zero uncovered ranges', () {
      final window = TimeRange(at(5), at(9));
      final extended = shift('s1', at(5), at(8), ['g1']);
      final next = shift('s2', at(7), at(9), ['g2']);

      expect(checker.uncovered([extended, next], [window]), isEmpty);
    });

    test('SHF-7 handles empty shift list across window boundaries', () {
      final window = TimeRange(at(3), at(7));
      expect(checker.uncovered(const [], [window]), [window]);
    });
  });
}
