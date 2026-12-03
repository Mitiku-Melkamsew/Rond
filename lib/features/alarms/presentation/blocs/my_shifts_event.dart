import 'package:equatable/equatable.dart';

import '../../domain/entities/offline_alarm_override.dart';

sealed class MyShiftsEvent extends Equatable {
  const MyShiftsEvent();
  @override
  List<Object?> get props => [];
}

class MyShiftsStarted extends MyShiftsEvent {
  const MyShiftsStarted();
}

class MyShiftsGlobalToggled extends MyShiftsEvent {
  const MyShiftsGlobalToggled(this.enabled);
  final bool enabled;
  @override
  List<Object?> get props => [enabled];
}

class MyShiftsLeadMinutesChanged extends MyShiftsEvent {
  const MyShiftsLeadMinutesChanged(this.minutes);
  final int minutes;
  @override
  List<Object?> get props => [minutes];
}

class MyShiftsShiftAlarmToggled extends MyShiftsEvent {
  const MyShiftsShiftAlarmToggled({required this.shiftId, required this.on});
  final String shiftId;
  final bool on;
  @override
  List<Object?> get props => [shiftId, on];
}

class MyShiftsOfflineAlarmSaved extends MyShiftsEvent {
  const MyShiftsOfflineAlarmSaved(this.item);
  final OfflineAlarmOverride item;
  @override
  List<Object?> get props => [item];
}

class MyShiftsOfflineAlarmDeleted extends MyShiftsEvent {
  const MyShiftsOfflineAlarmDeleted(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

class MyShiftsAlarmReadinessChecked extends MyShiftsEvent {
  const MyShiftsAlarmReadinessChecked();
}
