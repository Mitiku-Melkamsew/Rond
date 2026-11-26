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

  @override
  List<Object?> get props => [exactAlarm, notifications, batteryUnrestricted];
}
