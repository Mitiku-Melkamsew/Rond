import 'package:equatable/equatable.dart';

class AlarmPermissionStatus extends Equatable {
  const AlarmPermissionStatus({
    this.exactAlarm,
    this.notifications,
    this.batteryUnrestricted,
    this.autostartRequired = false,
    this.autostartConfirmed = false,
  });

  final bool? exactAlarm;
  final bool? notifications;
  final bool? batteryUnrestricted;
  final bool autostartRequired;
  final bool autostartConfirmed;

  bool get needsExactAlarm => exactAlarm == false;
  bool get needsNotifications => notifications == false;
  bool get needsBattery => batteryUnrestricted == false;
  bool get needsAutostart => autostartRequired && !autostartConfirmed;

  bool get hasIncomplete =>
      needsExactAlarm || needsNotifications || needsBattery || needsAutostart;

  bool get isReady =>
      !hasIncomplete &&
      exactAlarm != false &&
      notifications != false &&
      batteryUnrestricted != false;

  @override
  List<Object?> get props => [
    exactAlarm,
    notifications,
    batteryUnrestricted,
    autostartRequired,
    autostartConfirmed,
  ];
}
