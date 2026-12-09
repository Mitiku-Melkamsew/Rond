import 'package:equatable/equatable.dart';

class AlarmPermissionStatus extends Equatable {
  const AlarmPermissionStatus({
    this.exactAlarm,
    this.notifications,
    this.fullScreenIntent,
    this.batteryUnrestricted,
    this.autostartRequired = false,
    this.autostartConfirmed = false,
  });

  final bool? exactAlarm;
  final bool? notifications;
  final bool? fullScreenIntent;
  final bool? batteryUnrestricted;
  final bool autostartRequired;
  final bool autostartConfirmed;

  bool get needsExactAlarm => exactAlarm == false;
  bool get needsNotifications => notifications == false;
  bool get needsFullScreenIntent => fullScreenIntent == false;
  bool get needsBattery => batteryUnrestricted == false;
  bool get needsAutostart => autostartRequired && !autostartConfirmed;

  bool get hasIncomplete =>
      needsExactAlarm ||
      needsNotifications ||
      needsFullScreenIntent ||
      needsBattery ||
      needsAutostart;

  int get totalChecks => autostartRequired ? 5 : 4;

  int get missingCount => [
    needsExactAlarm,
    needsNotifications,
    needsFullScreenIntent,
    needsBattery,
    if (autostartRequired) needsAutostart,
  ].where((x) => x).length;

  int get passedChecks => totalChecks - missingCount;

  bool get isReady =>
      !hasIncomplete &&
      exactAlarm != false &&
      notifications != false &&
      fullScreenIntent != false &&
      batteryUnrestricted != false;

  @override
  List<Object?> get props => [
    exactAlarm,
    notifications,
    fullScreenIntent,
    batteryUnrestricted,
    autostartRequired,
    autostartConfirmed,
  ];
}
