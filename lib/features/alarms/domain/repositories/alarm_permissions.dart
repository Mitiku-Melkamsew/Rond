import '../entities/alarm_permission_status.dart';

/// Platform boundary for Android alarm/notification permissions (ALM-2).
abstract interface class AlarmPermissions {
  Future<AlarmPermissionStatus> checkStatus();
  Future<void> requestExactAlarm();
  Future<void> requestNotifications();
  Future<void> requestFullScreenIntent() async {}
  Future<void> openBatterySettings();
  Future<void> ensureForTest();
  Future<void> confirmAutostart();
}
