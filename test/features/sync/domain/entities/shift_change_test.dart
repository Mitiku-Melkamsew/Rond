import 'package:flutter_test/flutter_test.dart';
import 'package:rond/features/sync/domain/entities/shift_change.dart';

ShiftChange _change({
  required String id,
  required String shiftId,
  required ShiftChangeKind kind,
  required DateTime detectedAt,
}) => ShiftChange(
  id: id,
  shiftId: shiftId,
  placeId: 'p1',
  placeName: 'Place',
  kind: kind,
  detectedAt: detectedAt,
);

void main() {
  test('UPD-1 keeps the newest change per shift', () {
    final older = _change(
      id: 'asg_s1',
      shiftId: 's1',
      kind: ShiftChangeKind.assigned,
      detectedAt: DateTime.utc(2026, 12, 1, 10),
    );
    final newer = _change(
      id: 'chg_s1',
      shiftId: 's1',
      kind: ShiftChangeKind.changed,
      detectedAt: DateTime.utc(2026, 12, 1, 12),
    );

    final latest = latestChangeByShift([newer, older]);

    expect(latest['s1'], newer);
  });

  test('UPD-1 keeps unrelated shifts side by side', () {
    final first = _change(
      id: 'chg_s1',
      shiftId: 's1',
      kind: ShiftChangeKind.changed,
      detectedAt: DateTime.utc(2026, 12, 1, 10),
    );
    final second = _change(
      id: 'asg_s2',
      shiftId: 's2',
      kind: ShiftChangeKind.assigned,
      detectedAt: DateTime.utc(2026, 12, 1, 9),
    );

    final latest = latestChangeByShift([first, second]);

    expect(latest, {'s1': first, 's2': second});
  });
}
