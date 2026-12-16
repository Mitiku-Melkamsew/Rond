import 'package:equatable/equatable.dart';

enum ShiftChangeKind { changed, removed, added, assigned, availabilityChanged }

/// The most recent recorded change for each shift, so a screen that shows one
/// row per shift never falls back to an older assignment or move.
Map<String, ShiftChange> latestChangeByShift(Iterable<ShiftChange> changes) {
  final latest = <String, ShiftChange>{};
  for (final change in changes) {
    final previous = latest[change.shiftId];
    if (previous == null || change.detectedAt.isAfter(previous.detectedAt)) {
      latest[change.shiftId] = change;
    }
  }
  return latest;
}

class ShiftChange extends Equatable {
  const ShiftChange({
    required this.id,
    required this.shiftId,
    required this.placeId,
    required this.placeName,
    required this.kind,
    this.oldStart,
    this.oldEnd,
    this.newStart,
    this.newEnd,
    required this.detectedAt,
    this.seen = false,
    this.forMe = false,
    this.subjectName,
  });

  final String id;
  final String shiftId;
  final String placeId;
  final String placeName;
  final ShiftChangeKind kind;
  final DateTime? oldStart;
  final DateTime? oldEnd;
  final DateTime? newStart;
  final DateTime? newEnd;
  final DateTime detectedAt;
  final bool seen;

  /// True when the signed-in guard is on the affected shift.
  final bool forMe;
  final String? subjectName;

  @override
  List<Object?> get props => [
    id,
    shiftId,
    placeId,
    placeName,
    kind,
    oldStart,
    oldEnd,
    newStart,
    newEnd,
    detectedAt,
    seen,
    forMe,
    subjectName,
  ];
}
