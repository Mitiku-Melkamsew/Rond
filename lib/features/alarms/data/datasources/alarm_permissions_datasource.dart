import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../domain/entities/alarm_permission_status.dart';
import '../../domain/repositories/alarm_permissions.dart';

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
  ]);

  final PermissionGateway _gateway;

  Future<bool?> _safeIsGranted(Permission p) async {
    try {
      return await _gateway.isGranted(p);
    } on MissingPluginException {
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _requestOrOpenSettings(Permission p) async {
    try {
      final granted = await _gateway.request(p);
      if (!granted) {
        await _gateway.openSettings();
      }
    } on MissingPluginException {
      // Ignored outside platform runtime.
    } catch (_) {
      await openBatterySettings();
    }
  }

  @override
  Future<AlarmPermissionStatus> checkStatus() async => AlarmPermissionStatus(
    exactAlarm: await _safeIsGranted(Permission.scheduleExactAlarm),
    notifications: await _safeIsGranted(Permission.notification),
    batteryUnrestricted: await _safeIsGranted(
      Permission.ignoreBatteryOptimizations,
    ),
  );

  @override
  Future<void> requestExactAlarm() =>
      _requestOrOpenSettings(Permission.scheduleExactAlarm);

  @override
  Future<void> requestNotifications() =>
      _requestOrOpenSettings(Permission.notification);

  @override
  Future<void> openBatterySettings() async {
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
