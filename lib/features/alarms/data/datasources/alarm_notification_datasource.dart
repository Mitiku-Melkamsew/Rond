import 'dart:typed_data';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// Thin testable wrapper around [FlutterLocalNotificationsPlugin] (ALM-2, ALM-3).
abstract interface class AlarmNotificationApi {
  Future<void> initialize();
  Future<void> cancelAll();
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledAtUtc,
    required AndroidScheduleMode mode,
  });
}

class FlutterLocalAlarmNotificationApi implements AlarmNotificationApi {
  FlutterLocalAlarmNotificationApi([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const _channelId = 'rond_shift_alarms';
  static const _channelName = 'Shift alarms';
  static const _channelDescription =
      'Exact alarms before scheduled night watch shifts.';
  static const _flagInsistent = 4;

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  late final NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      sound: const UriAndroidNotificationSound(
        'content://settings/system/alarm_alert',
      ),
      enableVibration: true,
      enableLights: true,
      fullScreenIntent: true,
      visibility: NotificationVisibility.public,
      additionalFlags: Int32List.fromList(const [_flagInsistent]),
    ),
  );

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            _channelName,
            description: _channelDescription,
            importance: Importance.max,
            bypassDnd: true,
            playSound: true,
            sound: UriAndroidNotificationSound(
              'content://settings/system/alarm_alert',
            ),
            enableVibration: true,
            enableLights: true,
            audioAttributesUsage: AudioAttributesUsage.alarm,
          ),
        );
    _initialized = true;
  }

  @override
  Future<void> cancelAll() => _plugin.cancelAll();

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledAtUtc,
    required AndroidScheduleMode mode,
  }) => _plugin.zonedSchedule(
    id: id,
    title: title,
    body: body,
    scheduledDate: scheduledAtUtc,
    notificationDetails: _details,
    androidScheduleMode: mode,
  );
}
