import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:rond/features/alarms/data/datasources/alarm_permissions_datasource.dart';
import 'package:rond/features/alarms/data/datasources/native_alarm_datasource.dart';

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
      'checkStatus reads all 3 permissions and falls back to nativeApi when plugin throws',
      () async {
        when(
          () => gateway.isGranted(Permission.scheduleExactAlarm),
        ).thenThrow(MissingPluginException());
        when(
          () => nativeApi.canScheduleExactAlarms(),
        ).thenAnswer((_) async => true);
        when(
          () => gateway.isGranted(Permission.notification),
        ).thenAnswer((_) async => true);
        when(
          () => gateway.isGranted(Permission.ignoreBatteryOptimizations),
        ).thenThrow(Exception('boom'));
        when(
          () => nativeApi.isIgnoringBatteryOptimizations(),
        ).thenAnswer((_) async => false);

        final status = await perms.checkStatus();
        expect(status.exactAlarm, isTrue);
        expect(status.notifications, isTrue);
        expect(status.batteryUnrestricted, isFalse);

        when(
          () => nativeApi.isIgnoringBatteryOptimizations(),
        ).thenThrow(Exception('native err'));
        final permsNoNative = DeviceAlarmPermissions(gateway);
        final nullStatus = await permsNoNative.checkStatus();
        expect(nullStatus.exactAlarm, isNull);
        expect(nullStatus.batteryUnrestricted, isNull);
      },
    );

    test(
      'requestExactAlarm, requestNotifications, openBatterySettings, and ensureForTest cover all branches',
      () async {
        when(
          () => gateway.request(Permission.scheduleExactAlarm),
        ).thenAnswer((_) async => false);
        when(() => nativeApi.openExactAlarmSettings()).thenAnswer((_) async {});
        when(
          () => gateway.request(Permission.notification),
        ).thenAnswer((_) async => true);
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

        when(
          () => gateway.request(Permission.notification),
        ).thenThrow(MissingPluginException());
        await perms.requestNotifications();

        when(
          () => gateway.request(Permission.scheduleExactAlarm),
        ).thenThrow(Exception('unexpected'));
        when(
          () => nativeApi.openBatteryOptimizationSettings(),
        ).thenThrow(Exception('native battery err'));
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
        verify(() => gateway.request(Permission.scheduleExactAlarm)).called(4);

        when(
          () => gateway.isGranted(any()),
        ).thenThrow(Exception('ignore error'));
        await perms.ensureForTest();
      },
    );
  });

  group('MethodChannelNativeAlarmApi', () {
    test(
      'forwards all 6 methods across the com.rond.rond/alarms channel',
      () async {
        final calls = <MethodCall>[];
        const channel = MethodChannel('com.rond.rond/alarms');
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              calls.add(call);
              if (call.method == 'canScheduleExactAlarms') return true;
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
        expect(await api.isIgnoringBatteryOptimizations(), isFalse);
        await api.openBatteryOptimizationSettings();
        await api.openExactAlarmSettings();

        expect(calls.map((c) => c.method).toList(), [
          'cancelAll',
          'scheduleAll',
          'canScheduleExactAlarms',
          'isIgnoringBatteryOptimizations',
          'openBatteryOptimizationSettings',
          'openExactAlarmSettings',
        ]);
      },
    );
  });
}
