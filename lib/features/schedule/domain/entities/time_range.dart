import 'package:equatable/equatable.dart';

import 'shift.dart';

class TimeRange extends Equatable {
  const TimeRange(this.start, this.end);

  final DateTime start;
  final DateTime end;

  @override
  List<Object?> get props => [start, end];
}

/// SHF-7. Finds periods inside each night window with no guard on duty.
/// A shift with no guards covers nothing. Overlaps are fine and never reported.
class CoverageChecker {
  const CoverageChecker();

  List<TimeRange> uncovered(List<Shift> shifts, List<TimeRange> nightWindows) {
    final covering = shifts.where((s) => s.guardIds.isNotEmpty).toList();
    final result = <TimeRange>[];
    for (final w in nightWindows) {
      final parts = <TimeRange>[
        for (final s in covering)
          if (s.end.isAfter(w.start) && s.start.isBefore(w.end))
            TimeRange(
              s.start.isBefore(w.start) ? w.start : s.start,
              s.end.isAfter(w.end) ? w.end : s.end,
            ),
      ]..sort((a, b) => a.start.compareTo(b.start));
      var cursor = w.start;
      for (final p in parts) {
        if (p.start.isAfter(cursor)) result.add(TimeRange(cursor, p.start));
        if (p.end.isAfter(cursor)) cursor = p.end;
      }
      if (cursor.isBefore(w.end)) result.add(TimeRange(cursor, w.end));
    }
    return result;
  }
}
