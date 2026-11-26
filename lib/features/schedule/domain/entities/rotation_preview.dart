import 'package:equatable/equatable.dart';

import '../../../members/domain/entities/app_user.dart';
import 'shift.dart';
import 'time_range.dart';

class RotationPreviewLine extends Equatable {
  const RotationPreviewLine({
    required this.start,
    required this.end,
    required this.guardNames,
    required this.changed,
  });

  final DateTime start;
  final DateTime end;
  final List<String> guardNames;
  final bool changed;

  bool get uncovered => guardNames.isEmpty;

  @override
  List<Object?> get props => [start, end, guardNames, changed];
}

class RotationPreviewNight extends Equatable {
  const RotationPreviewNight(
    this.date,
    this.lines, {
    this.uncovered = const [],
  });

  final DateTime date;
  final List<RotationPreviewLine> lines;
  final List<TimeRange> uncovered;

  @override
  List<Object?> get props => [date, lines, uncovered];
}

class RotationPreview extends Equatable {
  const RotationPreview({
    required this.placeName,
    required this.nights,
    required this.shifts,
    required this.beforeShifts,
    required this.usersById,
    required this.from,
    required this.to,
    required this.changedCount,
    required this.uncoveredCount,
  });

  final String placeName;
  final List<RotationPreviewNight> nights;
  final List<GeneratedShift> shifts;
  final List<Shift> beforeShifts;
  final Map<String, AppUser> usersById;
  final DateTime from;
  final DateTime to;
  final int changedCount;
  final int uncoveredCount;

  @override
  List<Object?> get props => [
    placeName,
    nights,
    shifts,
    beforeShifts,
    usersById,
    from,
    to,
    changedCount,
    uncoveredCount,
  ];
}
