import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../domain/entities/alarm_permission_status.dart';
import '../../domain/repositories/alarm_permissions.dart';
import 'native_alarm_datasource.dart';

/// Thin injectable bridge over `permission_handler` static helpers for 100% testability.
abstract interface class PermissionGateway {
  Future<bool> isGranted(Permission permission);
  Future<bool> request(Permission permission);
  Future<bool> openSettings();
}

class PlatformPermissionGateway implements PermissionGateway {
  const PlatformPermissionGateway();

  @override
  Future<bool> isGranted(Permission permission) => permission.isGranted;

  @override
  Future<bool> request(Permission permission) async =>
      (await permission.request()).isGranted;

  @override
  Future<bool> openSettings() => openAppSettings();
}

class DeviceAlarmPermissions implements AlarmPermissions {
  const DeviceAlarmPermissions([
    this._gateway = const PlatformPermissionGateway(),
    this._nativeApi,
  ]);

  final PermissionGateway _gateway;
  final NativeAlarmApi? _nativeApi;

  Future<bool?> _safeIsGranted(
    Permission p, [
    Future<bool?> Function()? nativeFallback,
  ]) async {
    try {
      return await _gateway.isGranted(p);
    } on MissingPluginException {
      return await _safeNativeBool(nativeFallback);
    } catch (_) {
      return await _safeNativeBool(nativeFallback);
    }
  }

  Future<bool?> _safeNativeBool(Future<bool?> Function()? fn) async {
    if (fn == null) return null;
    try {
      return await fn();
    } catch (_) {
      return null;
    }
  }

  Future<void> _requestOrOpen(
    Permission p,
    Future<void> Function()? nativeOpener,
  ) async {
    try {
      final granted = await _gateway.request(p);
      if (!granted) {
        if (nativeOpener != null) {
          await nativeOpener();
        } else {
          await _gateway.openSettings();
        }
      }
    } on MissingPluginException {
      // Ignored outside platform runtime.
    } catch (_) {
      await openBatterySettings();
    }
  }

  @override
  Future<AlarmPermissionStatus> checkStatus() async => AlarmPermissionStatus(
    exactAlarm: await _safeIsGranted(
      Permission.scheduleExactAlarm,
      _nativeApi?.canScheduleExactAlarms,
    ),
    notifications: await _safeIsGranted(Permission.notification),
    batteryUnrestricted: await _safeIsGranted(
      Permission.ignoreBatteryOptimizations,
      _nativeApi?.isIgnoringBatteryOptimizations,
    ),
  );

  @override
  Future<void> requestExactAlarm() => _requestOrOpen(
    Permission.scheduleExactAlarm,
    _nativeApi?.openExactAlarmSettings,
  );

  @override
  Future<void> requestNotifications() =>
      _requestOrOpen(Permission.notification, null);

  @override
  Future<void> openBatterySettings() async {
    if (_nativeApi != null) {
      try {
        await _nativeApi.openBatteryOptimizationSettings();
        return;
      } catch (_) {}
    }
    try {
      await _gateway.openSettings();
    } catch (_) {}
  }

  @override
  Future<void> ensureForTest() async {
    try {
      if (!(await _gateway.isGranted(Permission.notification))) {
        await _gateway.request(Permission.notification);
      }
      if (!(await _gateway.isGranted(Permission.scheduleExactAlarm))) {
        await _gateway.request(Permission.scheduleExactAlarm);
      }
    } catch (_) {}
  }
}
