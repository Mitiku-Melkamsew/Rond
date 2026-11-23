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
/// A shift with no guards does not cover anything. Overlaps are fine and never reported.
class CoverageChecker {
  const CoverageChecker();

  List<TimeRange> uncovered(List<Shift> shifts, List<TimeRange> nightWindows) =>
      throw UnimplementedError('CoverageChecker.uncovered: see SRS SHF-7');
}
