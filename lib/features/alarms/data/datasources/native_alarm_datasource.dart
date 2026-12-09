import 'package:flutter/services.dart';

/// Platform boundary for the native Android AlarmClock engine (`com.rond.rond/alarms`).
abstract interface class NativeAlarmApi {
  Future<void> cancelAll();
  Future<void> scheduleAll(List<Map<String, Object>> alarms);
  Future<bool?> canScheduleExactAlarms();
  Future<bool?> areNotificationsEnabled();
  Future<bool?> canUseFullScreenIntent() async => true;
  Future<bool?> isIgnoringBatteryOptimizations();
  Future<void> openBatteryOptimizationSettings();
  Future<void> openExactAlarmSettings();
  Future<void> openNotificationSettings();
  Future<void> openFullScreenIntentSettings() async {}
  Future<Map<String, Object?>?> getAlarmSetupInfo();
  Future<void> setAutostartConfirmed(bool confirmed);
  Future<void> setAlarmPreferences({
    required int snoozeMinutes,
    required String ringtoneKey,
    String? ringtoneUri,
  }) async {}
  Future<void> previewRingtone({
    required String ringtoneKey,
    String? ringtoneUri,
  }) async {}
  Future<void> stopRingtonePreview() async {}
  Future<Map<String, String>?> pickRingtone({String? existingUri}) async =>
      null;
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
  Future<bool?> canUseFullScreenIntent() =>
      _channel.invokeMethod<bool>('canUseFullScreenIntent');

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
  Future<void> openFullScreenIntentSettings() =>
      _channel.invokeMethod<void>('openFullScreenIntentSettings');

  @override
  Future<Map<String, Object?>?> getAlarmSetupInfo() =>
      _channel.invokeMapMethod<String, Object?>('getAlarmSetupInfo');

  @override
  Future<void> setAutostartConfirmed(bool confirmed) =>
      _channel.invokeMethod<void>('setAutostartConfirmed', confirmed);

  @override
  Future<void> setAlarmPreferences({
    required int snoozeMinutes,
    required String ringtoneKey,
    String? ringtoneUri,
  }) => _channel.invokeMethod<void>('setAlarmPreferences', {
    'snoozeMinutes': snoozeMinutes,
    'ringtoneKey': ringtoneKey,
    'ringtoneUri': ringtoneUri,
  });

  @override
  Future<void> previewRingtone({
    required String ringtoneKey,
    String? ringtoneUri,
  }) => _channel.invokeMethod<void>('previewRingtone', {
    'ringtoneKey': ringtoneKey,
    'ringtoneUri': ringtoneUri,
  });

  @override
  Future<void> stopRingtonePreview() =>
      _channel.invokeMethod<void>('stopRingtonePreview');

  @override
  Future<Map<String, String>?> pickRingtone({String? existingUri}) async {
    final map = await _channel.invokeMapMethod<String, dynamic>(
      'pickRingtone',
      existingUri,
    );
    if (map == null) return null;
    final uri = map['uri'] as String?;
    final name = map['name'] as String?;
    if (uri == null || uri.isEmpty) return null;
    return {'uri': uri, 'name': (name == null || name.isEmpty) ? 'Phone ringtone' : name};
  }
}
