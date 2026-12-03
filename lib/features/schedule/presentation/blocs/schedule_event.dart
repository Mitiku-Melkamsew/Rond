import 'package:equatable/equatable.dart';

sealed class ScheduleEvent extends Equatable {
  const ScheduleEvent();
  @override
  List<Object?> get props => [];
}

class ScheduleStarted extends ScheduleEvent {
  const ScheduleStarted(this.placeId, {this.initialNight});
  final String placeId;
  final DateTime? initialNight;
  @override
  List<Object?> get props => [placeId, initialNight];
}

class ScheduleDaysMoved extends ScheduleEvent {
  const ScheduleDaysMoved(this.days);
  final int days;
  @override
  List<Object?> get props => [days];
}

class ScheduleTodayRequested extends ScheduleEvent {
  const ScheduleTodayRequested();
}

class ScheduleNightSelected extends ScheduleEvent {
  const ScheduleNightSelected(this.night);
  final DateTime night;
  @override
  List<Object?> get props => [night];
}

class ScheduleNightResetRequested extends ScheduleEvent {
  const ScheduleNightResetRequested({
    required this.placeId,
    required this.fromNight,
  });
  final String placeId;
  final DateTime fromNight;

  @override
  List<Object?> get props => [placeId, fromNight];
}
