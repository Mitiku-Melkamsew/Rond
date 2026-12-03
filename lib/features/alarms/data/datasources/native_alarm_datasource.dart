import 'package:flutter/services.dart';

/// Platform boundary for the native Android AlarmClock engine (`com.rond.rond/alarms`).
abstract interface class NativeAlarmApi {
  Future<void> cancelAll();
  Future<void> scheduleAll(List<Map<String, Object>> alarms);
  Future<bool?> canScheduleExactAlarms();
  Future<bool?> areNotificationsEnabled();
  Future<bool?> isIgnoringBatteryOptimizations();
  Future<void> openBatteryOptimizationSettings();
  Future<void> openExactAlarmSettings();
  Future<void> openNotificationSettings();
  Future<Map<String, Object?>?> getAlarmSetupInfo();
  Future<void> setAutostartConfirmed(bool confirmed);
}

class MethodChannelNativeAlarmApi implements NativeAlarmApi {
  MethodChannelNativeAlarmApi([MethodChannel? channel])
    : _channel = channel ?? const MethodChannel('com.rond.rond/alarms');

  final MethodChannel _channel;

  @override
  Future<void> cancelAll() => _channel.invokeMethod<void>('cancelAll');

  @override
  Future<void> scheduleAll(List<Map<String, Object>> alarms) =>
      _channel.invokeMethod<void>('scheduleAll', alarms);

  @override
  Future<bool?> canScheduleExactAlarms() =>
      _channel.invokeMethod<bool>('canScheduleExactAlarms');

  @override
  Future<bool?> areNotificationsEnabled() =>
      _channel.invokeMethod<bool>('areNotificationsEnabled');

  @override
  Future<bool?> isIgnoringBatteryOptimizations() =>
      _channel.invokeMethod<bool>('isIgnoringBatteryOptimizations');

  @override
  Future<void> openBatteryOptimizationSettings() =>
      _channel.invokeMethod<void>('openBatteryOptimizationSettings');

  @override
  Future<void> openExactAlarmSettings() =>
      _channel.invokeMethod<void>('openExactAlarmSettings');

  @override
  Future<void> openNotificationSettings() =>
      _channel.invokeMethod<void>('openNotificationSettings');

  @override
  Future<Map<String, Object?>?> getAlarmSetupInfo() =>
      _channel.invokeMapMethod<String, Object?>('getAlarmSetupInfo');

  @override
  Future<void> setAutostartConfirmed(bool confirmed) =>
      _channel.invokeMethod<void>('setAutostartConfirmed', confirmed);
}
