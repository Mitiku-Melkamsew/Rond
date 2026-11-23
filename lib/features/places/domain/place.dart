import 'package:equatable/equatable.dart';

class Place extends Equatable {
  const Place({
    required this.id,
    required this.name,
    required this.guardsPerSlot,
    required this.rotationAnchorDate,
  });
  final String id;
  final String name;
  final int guardsPerSlot;
  final DateTime rotationAnchorDate; // calendar date, UTC midnight

  @override
  List<Object?> get props => [id, name, guardsPerSlot, rotationAnchorDate];
}

/// A repeating time window at a place (SRS 3.1). Durations are independent per slot.
class Slot extends Equatable {
  const Slot({
    required this.id,
    required this.placeId,
    required this.position,
    required this.startTime,
    required this.startDayOffset,
    required this.durationMinutes,
  });
  final String id;
  final String placeId;
  final int position;
  final Duration startTime; // wall-clock time of day
  final int
  startDayOffset; // 0 = same date as the night begins, 1 = after midnight
  final int durationMinutes;

  @override
  List<Object?> get props => [
    id,
    placeId,
    position,
    startTime,
    startDayOffset,
    durationMinutes,
  ];
}
