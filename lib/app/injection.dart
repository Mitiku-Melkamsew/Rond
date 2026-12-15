import 'dart:async';

import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timezone/timezone.dart' as tz;

import '../core/clock/clock.dart';
import '../core/connectivity/connectivity_monitor.dart';
import '../core/data/app_database.dart';
import '../core/time/community_time.dart';
import '../features/alarms/domain/repositories/alarm_permissions.dart';
import '../features/alarms/domain/repositories/native_alarm_api.dart';
import '../features/settings/domain/repositories/settings_repository.dart';
import 'di/alarms_di.dart';
import 'di/announcements_di.dart';
import 'di/auth_di.dart';
import 'di/core_di.dart';
import 'di/members_di.dart';
import 'di/places_di.dart';
import 'di/schedule_di.dart';
import 'di/settings_di.dart';
import 'di/sync_di.dart';

final sl = GetIt.instance;

/// UTC now from the injected [Clock]. Falls back to the system clock when
/// dependencies are not configured (for example in a focused widget test).
DateTime nowUtc() =>
    sl.isRegistered<Clock>() ? sl<Clock>().now() : const SystemClock().now();

StreamSubscription<String>? _timeZoneSub;

/// Composition root. Call after Supabase.initialize and timezone data are ready.
Future<void> configureDependencies({
  AppDatabase? database,
  SupabaseClient? supabaseClient,
  ConnectivityMonitor? connectivity,
  Clock? clock,
  AlarmPermissions? alarmPermissions,
  NativeAlarmApi? nativeAlarmApi,
}) async {
  await _timeZoneSub?.cancel();
  registerCoreDependencies(
    sl,
    database: database,
    supabaseClient: supabaseClient,
    connectivity: connectivity,
    clock: clock,
  );
  registerAlarmsDependencies(
    sl,
    alarmPermissions: alarmPermissions,
    nativeAlarmApi: nativeAlarmApi,
  );
  registerSyncDependencies(sl);
  registerAuthDependencies(sl);
  registerSettingsDependencies(sl);
  registerAnnouncementsDependencies(sl);
  registerPlacesDependencies(sl);
  registerMembersDependencies(sl);
  registerScheduleDependencies(sl);

  // Keep community time zone in step with synced setting (A-1).
  _timeZoneSub = sl<SettingsRepository>().watchTimeZone().listen((zone) {
    if (tz.timeZoneDatabase.locations.containsKey(zone)) {
      (sl<CommunityTime>() as TimezoneCommunityTime).zoneName = zone;
    }
  });
}
