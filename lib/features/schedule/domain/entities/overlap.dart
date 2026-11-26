import 'package:equatable/equatable.dart';

import 'shift.dart';

class Overlap extends Equatable {
  const Overlap(this.a, this.b);

  final Shift a;
  final Shift b;

  @override
  List<Object?> get props => [a, b];
}

/// SHF-9. Finds shifts (across ALL places) where a guard would be on duty twice at the same time.
class OverlapChecker {
  const OverlapChecker();

  List<Overlap> doubleBookings(List<Shift> allShifts, String guardId) {
    final mine = allShifts.where((s) => s.guardIds.contains(guardId)).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    final out = <Overlap>[];
    for (var i = 0; i < mine.length; i++) {
      for (var j = i + 1; j < mine.length; j++) {
        if (mine[j].start.isBefore(mine[i].end) &&
            mine[i].start.isBefore(mine[j].end)) {
          out.add(Overlap(mine[i], mine[j]));
        }
      }
    }
    return out;
  }

  /// Other shifts that [guardId] is already on during [start, end). Used while editing a shift.
  List<Shift> conflictsWith({
    required List<Shift> allShifts,
    required String guardId,
    required DateTime start,
    required DateTime end,
    String? ignoreShiftId,
  }) => allShifts
      .where(
        (s) =>
            s.id != ignoreShiftId &&
            s.guardIds.contains(guardId) &&
            s.start.isBefore(end) &&
            start.isBefore(s.end),
      )
      .toList();
}
