import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:rond/features/alarms/data/datasources/alarm_notification_datasource.dart';
import 'package:rond/features/alarms/data/datasources/alarm_permissions_datasource.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class _MockPermissionGateway extends Mock implements PermissionGateway {}

class _MockFlutterLocalNotificationsPlugin extends Mock
    implements FlutterLocalNotificationsPlugin {}

class _MockAndroidNotifications extends Mock
    implements AndroidFlutterLocalNotificationsPlugin {}

void main() {
  setUpAll(() {
    tzdata.initializeTimeZones();
    registerFallbackValue(Permission.notification);
    registerFallbackValue(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    registerFallbackValue(const AndroidNotificationChannel('id', 'name'));
    registerFallbackValue(tz.TZDateTime.utc(2026, 11, 25));
    registerFallbackValue(const NotificationDetails());
    registerFallbackValue(AndroidScheduleMode.exactAllowWhileIdle);
  });

  group('DeviceAlarmPermissions', () {
    late _MockPermissionGateway gateway;
    late DeviceAlarmPermissions perms;

    setUp(() {
      gateway = _MockPermissionGateway();
      perms = DeviceAlarmPermissions(gateway);
    });

    test(
      'checkStatus reads all 3 permissions and handles exceptions',
      () async {
        when(
          () => gateway.isGranted(Permission.scheduleExactAlarm),
        ).thenAnswer((_) async => true);
        when(
          () => gateway.isGranted(Permission.notification),
        ).thenThrow(MissingPluginException());
        when(
          () => gateway.isGranted(Permission.ignoreBatteryOptimizations),
        ).thenThrow(Exception('boom'));

        final status = await perms.checkStatus();
        expect(status.exactAlarm, isTrue);
        expect(status.notifications, isNull);
        expect(status.batteryUnrestricted, isNull);
      },
    );

    test(
      'requestExactAlarm, requestNotifications, openBatterySettings, and ensureForTest cover all branches',
      () async {
        when(
          () => gateway.request(Permission.scheduleExactAlarm),
        ).thenAnswer((_) async => false);
        when(
          () => gateway.request(Permission.notification),
        ).thenAnswer((_) async => true);
        when(() => gateway.openSettings()).thenAnswer((_) async => true);

        await perms.requestExactAlarm();
        verify(() => gateway.openSettings()).called(1);

        await perms.requestNotifications();
        verifyNever(() => gateway.openSettings());

        when(
          () => gateway.request(Permission.notification),
        ).thenThrow(MissingPluginException());
        await perms.requestNotifications();

        when(
          () => gateway.request(Permission.scheduleExactAlarm),
        ).thenThrow(Exception('unexpected'));
        when(() => gateway.openSettings()).thenThrow(Exception('settings err'));
        await perms.requestExactAlarm();

        await perms.openBatterySettings();

        when(
          () => gateway.isGranted(Permission.notification),
        ).thenAnswer((_) async => false);
        when(
          () => gateway.isGranted(Permission.scheduleExactAlarm),
        ).thenAnswer((_) async => false);
        when(
          () => gateway.request(Permission.notification),
        ).thenAnswer((_) async => true);
        when(
          () => gateway.request(Permission.scheduleExactAlarm),
        ).thenAnswer((_) async => true);
        await perms.ensureForTest();
        verify(() => gateway.request(Permission.notification)).called(3);
        verify(() => gateway.request(Permission.scheduleExactAlarm)).called(3);

        when(
          () => gateway.isGranted(any()),
        ).thenThrow(Exception('ignore error'));
        await perms.ensureForTest();
      },
    );
  });

  group('FlutterLocalAlarmNotificationApi', () {
    test(
      'initializes once with Android channel, cancels, and schedules',
      () async {
        final plugin = _MockFlutterLocalNotificationsPlugin();
        final android = _MockAndroidNotifications();

        when(
          () => plugin.initialize(settings: any(named: 'settings')),
        ).thenAnswer((_) async => true);
        when(
          () => plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >(),
        ).thenReturn(android);
        when(
          () => android.createNotificationChannel(any()),
        ).thenAnswer((_) async {});
        when(() => plugin.cancelAll()).thenAnswer((_) async {});
        when(
          () => plugin.zonedSchedule(
            id: any(named: 'id'),
            title: any(named: 'title'),
            body: any(named: 'body'),
            scheduledDate: any(named: 'scheduledDate'),
            notificationDetails: any(named: 'notificationDetails'),
            androidScheduleMode: any(named: 'androidScheduleMode'),
          ),
        ).thenAnswer((_) async {});

        final api = FlutterLocalAlarmNotificationApi(plugin);
        await api.initialize();
        await api.initialize(); // idempotent second call
        await api.cancelAll();
        final whenAt = tz.TZDateTime.utc(2026, 11, 26, 2);
        await api.schedule(
          id: 42,
          title: 'Shift',
          body: 'Market',
          scheduledAtUtc: whenAt,
          mode: AndroidScheduleMode.exactAllowWhileIdle,
        );

        verify(
          () => plugin.initialize(settings: any(named: 'settings')),
        ).called(1);
        verify(() => android.createNotificationChannel(any())).called(1);
        verify(() => plugin.cancelAll()).called(1);
        final captured =
            verify(
                  () => plugin.zonedSchedule(
                    id: 42,
                    title: 'Shift',
                    body: 'Market',
                    scheduledDate: whenAt,
                    notificationDetails: captureAny(
                      named: 'notificationDetails',
                    ),
                    androidScheduleMode:
                        AndroidScheduleMode.exactAllowWhileIdle,
                  ),
                ).captured.single
                as NotificationDetails;
        expect(
          captured.android?.additionalFlags,
          Int32List.fromList(const [4]),
        );
      },
    );
  });
}
