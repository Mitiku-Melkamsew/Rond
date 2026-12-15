import 'package:permission_handler/permission_handler.dart';

import '../../domain/entities/alarm_permission_status.dart';
import '../../domain/repositories/alarm_permissions.dart';
import '../../domain/repositories/native_alarm_api.dart';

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
  DeviceAlarmPermissions([
    this._gateway = const PlatformPermissionGateway(),
    this._nativeApi,
  ]);

  final PermissionGateway _gateway;
  final NativeAlarmApi? _nativeApi;
  bool _autostartConfirmed = false;

  Future<bool?> _safeIsGranted(
    Permission p, [
    Future<bool?> Function()? nativeCheck,
  ]) async {
    final native = await _safeNativeBool(nativeCheck);
    if (native != null) return native;
    try {
      return await _gateway.isGranted(p);
    } catch (_) {
      return null;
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
    Permission p, {
    Future<bool?> Function()? nativeCheck,
    Future<void> Function()? nativeOpener,
  }) async {
    final already = await _safeNativeBool(nativeCheck);
    if (already == true) return;
    var granted = false;
    try {
      granted = await _gateway.request(p);
    } catch (_) {
      granted = false;
    }
    if (!granted) {
      final after = await _safeNativeBool(nativeCheck);
      if (after == true) return;
      if (nativeOpener != null) {
        try {
          await nativeOpener();
          return;
        } catch (_) {}
      }
      try {
        await _gateway.openSettings();
      } catch (_) {}
    }
  }

  @override
  Future<AlarmPermissionStatus> checkStatus() async {
    final api = _nativeApi;
    if (api != null) {
      try {
        final info = await api.getAlarmSetupInfo();
        if (info != null) {
          final exactRequired = info['exactAlarmRequired'] as bool? ?? true;
          final exact = exactRequired ? (info['exactAlarm'] as bool?) : true;
          final notif = info['notifications'] as bool?;
          final fullScreen = info['fullScreenIntent'] as bool?;
          final battery = info['batteryUnrestricted'] as bool?;
          final autostartReq = info['autostartRequired'] as bool? ?? false;
          final autostartConf =
              (info['autostartConfirmed'] as bool? ?? false) ||
              _autostartConfirmed;
          return AlarmPermissionStatus(
            exactAlarm: exact,
            notifications: notif,
            fullScreenIntent: fullScreen,
            batteryUnrestricted: battery,
            autostartRequired: autostartReq,
            autostartConfirmed: autostartConf,
          );
        }
      } catch (_) {}
    }
    return AlarmPermissionStatus(
      exactAlarm: await _safeIsGranted(
        Permission.scheduleExactAlarm,
        _nativeApi?.canScheduleExactAlarms,
      ),
      notifications: await _safeIsGranted(
        Permission.notification,
        _nativeApi?.areNotificationsEnabled,
      ),
      fullScreenIntent: await _safeNativeBool(
        _nativeApi?.canUseFullScreenIntent,
      ),
      batteryUnrestricted: await _safeIsGranted(
        Permission.ignoreBatteryOptimizations,
        _nativeApi?.isIgnoringBatteryOptimizations,
      ),
      autostartConfirmed: _autostartConfirmed,
    );
  }

  @override
  Future<void> confirmAutostart() async {
    _autostartConfirmed = true;
    try {
      await _nativeApi?.setAutostartConfirmed(true);
    } catch (_) {}
  }

  @override
  Future<void> requestExactAlarm() => _requestOrOpen(
    Permission.scheduleExactAlarm,
    nativeCheck: _nativeApi?.canScheduleExactAlarms,
    nativeOpener: _nativeApi?.openExactAlarmSettings,
  );

  @override
  Future<void> requestNotifications() => _requestOrOpen(
    Permission.notification,
    nativeCheck: _nativeApi?.areNotificationsEnabled,
    nativeOpener: _nativeApi?.openNotificationSettings,
  );

  @override
  Future<void> requestFullScreenIntent() async {
    if (_nativeApi != null) {
      try {
        await _nativeApi.openFullScreenIntentSettings();
        return;
      } catch (_) {}
    }
    try {
      await _gateway.openSettings();
    } catch (_) {}
  }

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
      final notifOk = await _safeIsGranted(
        Permission.notification,
        _nativeApi?.areNotificationsEnabled,
      );
      if (notifOk != true) {
        await _gateway.request(Permission.notification);
      }
      final exactOk = await _safeIsGranted(
        Permission.scheduleExactAlarm,
        _nativeApi?.canScheduleExactAlarms,
      );
      if (exactOk != true) {
        await _gateway.request(Permission.scheduleExactAlarm);
      }
    } catch (_) {}
  }
}
