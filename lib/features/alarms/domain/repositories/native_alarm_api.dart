/// Platform boundary for the native Android AlarmClock engine
/// (`com.rond.rond/alarms`). Pure Dart so presentation and data can depend on it
/// without importing the Flutter method-channel implementation.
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
