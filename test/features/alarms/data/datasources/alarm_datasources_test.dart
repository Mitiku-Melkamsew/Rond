import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:rond/features/alarms/data/datasources/alarm_permissions_datasource.dart';
import 'package:rond/features/alarms/data/datasources/native_alarm_datasource.dart';
import 'package:rond/features/alarms/domain/repositories/native_alarm_api.dart';

class _MockPermissionGateway extends Mock implements PermissionGateway {}

class _MockNativeAlarmApi extends Mock implements NativeAlarmApi {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(Permission.notification);
  });

  group('DeviceAlarmPermissions', () {
    late _MockPermissionGateway gateway;
    late _MockNativeAlarmApi nativeApi;
    late DeviceAlarmPermissions perms;

    setUp(() {
      gateway = _MockPermissionGateway();
      nativeApi = _MockNativeAlarmApi();
      perms = DeviceAlarmPermissions(gateway, nativeApi);
    });

    test(
      'ALM-2 checkStatus uses getAlarmSetupInfo for phone-specific requirements and falls back cleanly',
      () async {
        when(() => nativeApi.getAlarmSetupInfo()).thenAnswer(
          (_) async => <String, Object?>{
            'exactAlarm': false,
            'exactAlarmRequired': false,
            'notifications': true,
            'batteryUnrestricted': true,
            'autostartRequired': true,
            'autostartConfirmed': false,
          },
        );
        when(
          () => nativeApi.setAutostartConfirmed(true),
        ).thenAnswer((_) async {});

        final status = await perms.checkStatus();
        // exactAlarmRequired == false on older Android => treated as ready.
        expect(status.exactAlarm, isTrue);
        expect(status.notifications, isTrue);
        expect(status.batteryUnrestricted, isTrue);
        expect(status.autostartRequired, isTrue);
        expect(status.needsAutostart, isTrue);
        expect(status.hasIncomplete, isTrue);

        await perms.confirmAutostart();
        verify(() => nativeApi.setAutostartConfirmed(true)).called(1);
        final afterConfirm = await perms.checkStatus();
        expect(afterConfirm.needsAutostart, isFalse);
        expect(afterConfirm.hasIncomplete, isFalse);
        expect(afterConfirm.isReady, isTrue);

        // Fallback when getAlarmSetupInfo returns null.
        when(() => nativeApi.getAlarmSetupInfo()).thenAnswer((_) async => null);
        when(
          () => nativeApi.canScheduleExactAlarms(),
        ).thenAnswer((_) async => true);
        when(
          () => nativeApi.areNotificationsEnabled(),
        ).thenAnswer((_) async => false);
        when(
          () => nativeApi.isIgnoringBatteryOptimizations(),
        ).thenThrow(Exception('native err'));
        when(
          () => gateway.isGranted(Permission.ignoreBatteryOptimizations),
        ).thenAnswer((_) async => true);

        final fallbackStatus = await perms.checkStatus();
        expect(fallbackStatus.exactAlarm, isTrue);
        expect(fallbackStatus.notifications, isFalse);
        expect(fallbackStatus.batteryUnrestricted, isTrue);
        verifyNever(() => gateway.isGranted(Permission.scheduleExactAlarm));
        verifyNever(() => gateway.isGranted(Permission.notification));

        when(
          () => gateway.isGranted(Permission.scheduleExactAlarm),
        ).thenThrow(MissingPluginException());
        when(
          () => gateway.isGranted(Permission.notification),
        ).thenAnswer((_) async => true);
        when(
          () => gateway.isGranted(Permission.ignoreBatteryOptimizations),
        ).thenThrow(Exception('boom'));
        final permsNoNative = DeviceAlarmPermissions(gateway);
        final nullStatus = await permsNoNative.checkStatus();
        expect(nullStatus.exactAlarm, isNull);
        expect(nullStatus.notifications, isTrue);
        expect(nullStatus.batteryUnrestricted, isNull);
      },
    );

    test(
      'ALM-2 requestExactAlarm, requestNotifications, openBatterySettings, and ensureForTest cover all branches',
      () async {
        when(
          () => nativeApi.canScheduleExactAlarms(),
        ).thenAnswer((_) async => false);
        when(
          () => gateway.request(Permission.scheduleExactAlarm),
        ).thenAnswer((_) async => false);
        when(() => nativeApi.openExactAlarmSettings()).thenAnswer((_) async {});

        when(
          () => nativeApi.areNotificationsEnabled(),
        ).thenAnswer((_) async => false);
        when(
          () => gateway.request(Permission.notification),
        ).thenAnswer((_) async => true);
        when(
          () => nativeApi.openNotificationSettings(),
        ).thenAnswer((_) async {});
        when(
          () => nativeApi.openBatteryOptimizationSettings(),
        ).thenAnswer((_) async {});
        when(() => gateway.openSettings()).thenAnswer((_) async => true);

        await perms.requestExactAlarm();
        verify(() => nativeApi.openExactAlarmSettings()).called(1);

        // Without nativeApi, falls back to gateway.openSettings().
        await DeviceAlarmPermissions(gateway).requestExactAlarm();
        verify(() => gateway.openSettings()).called(1);

        await perms.requestNotifications();
        verifyNever(() => nativeApi.openNotificationSettings());

        when(
          () => gateway.request(Permission.notification),
        ).thenThrow(MissingPluginException());
        await perms.requestNotifications();
        verify(() => nativeApi.openNotificationSettings()).called(1);

        when(
          () => nativeApi.openBatteryOptimizationSettings(),
        ).thenThrow(Exception('native battery err'));
        when(() => gateway.openSettings()).thenThrow(Exception('settings err'));
        await perms.openBatterySettings();
        verify(() => gateway.openSettings()).called(1);

        when(
          () => gateway.request(Permission.notification),
        ).thenAnswer((_) async => true);
        await perms.ensureForTest();
        verify(() => gateway.request(Permission.notification)).called(3);
        verify(() => gateway.request(Permission.scheduleExactAlarm)).called(3);

        when(
          () => nativeApi.areNotificationsEnabled(),
        ).thenAnswer((_) async => true);
        when(
          () => nativeApi.canScheduleExactAlarms(),
        ).thenAnswer((_) async => true);
        await perms.ensureForTest();
        // Already granted via nativeApi: should not prompt again.
        verifyNoMoreInteractions(gateway);
      },
    );
  });

  group('MethodChannelNativeAlarmApi', () {
    test(
      'ALM-3 forwards all 8 methods across the com.rond.rond/alarms channel',
      () async {
        final calls = <MethodCall>[];
        const channel = MethodChannel('com.rond.rond/alarms');
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              calls.add(call);
              if (call.method == 'canScheduleExactAlarms') return true;
              if (call.method == 'areNotificationsEnabled') return true;
              if (call.method == 'isIgnoringBatteryOptimizations') return false;
              return null;
            });
        addTearDown(
          () => TestDefaultBinaryMessengerBinding
              .instance
              .defaultBinaryMessenger
              .setMockMethodCallHandler(channel, null),
        );

        final api = MethodChannelNativeAlarmApi();
        await api.cancelAll();
        await api.scheduleAll([
          {
            'id': 42,
            'shiftId': 's1',
            'triggerAtMillis': 1234567890,
            'title': 'Shift',
            'body': 'Market',
          },
        ]);
        expect(await api.canScheduleExactAlarms(), isTrue);
        expect(await api.areNotificationsEnabled(), isTrue);
        expect(await api.isIgnoringBatteryOptimizations(), isFalse);
        await api.openBatteryOptimizationSettings();
        await api.openExactAlarmSettings();
        await api.openNotificationSettings();
        await api.getAlarmSetupInfo();
        await api.setAutostartConfirmed(true);

        expect(calls.map((c) => c.method).toList(), [
          'cancelAll',
          'scheduleAll',
          'canScheduleExactAlarms',
          'areNotificationsEnabled',
          'isIgnoringBatteryOptimizations',
          'openBatteryOptimizationSettings',
          'openExactAlarmSettings',
          'openNotificationSettings',
          'getAlarmSetupInfo',
          'setAutostartConfirmed',
        ]);
      },
    );
  });
}
