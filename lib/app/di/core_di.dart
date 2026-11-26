import 'package:drift_flutter/drift_flutter.dart';
import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/clock/clock.dart';
import '../../core/config/env.dart';
import '../../core/connectivity/connectivity_monitor.dart';
import '../../core/data/app_database.dart';
import '../../core/time/community_time.dart';

void registerCoreDependencies(
  GetIt sl, {
  AppDatabase? database,
  SupabaseClient? supabaseClient,
  ConnectivityMonitor? connectivity,
  Clock? clock,
}) {
  sl
    ..registerSingleton<Clock>(clock ?? const SystemClock())
    ..registerSingleton<SupabaseClient>(
      supabaseClient ?? Supabase.instance.client,
    )
    ..registerSingleton<AppDatabase>(
      database ?? AppDatabase(driftDatabase(name: 'rond')),
    )
    ..registerSingleton<ConnectivityMonitor>(
      connectivity ?? ConnectivityPlusMonitor(),
    )
    ..registerSingleton<CommunityTime>(
      TimezoneCommunityTime(Env.defaultTimeZone),
    );
}
