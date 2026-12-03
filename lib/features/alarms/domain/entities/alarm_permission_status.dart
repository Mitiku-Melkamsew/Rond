import 'package:equatable/equatable.dart';

class AlarmPermissionStatus extends Equatable {
  const AlarmPermissionStatus({
    this.exactAlarm,
    this.notifications,
    this.batteryUnrestricted,
  });

  final bool? exactAlarm;
  final bool? notifications;
  final bool? batteryUnrestricted;

  bool get isReady =>
      exactAlarm == true && notifications == true && batteryUnrestricted == true;

  bool get hasIncomplete =>
      exactAlarm == false ||
      notifications == false ||
      batteryUnrestricted == false;

  @override
  List<Object?> get props => [exactAlarm, notifications, batteryUnrestricted];
}
