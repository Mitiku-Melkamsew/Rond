import 'package:equatable/equatable.dart';

enum ShiftChangeKind { changed, removed, added, assigned, availabilityChanged }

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
