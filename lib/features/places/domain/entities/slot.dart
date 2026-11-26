import 'package:equatable/equatable.dart';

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
  final int startDayOffset; // 0 = same night date, 1 = after midnight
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
