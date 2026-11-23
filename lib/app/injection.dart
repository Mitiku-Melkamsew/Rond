import 'package:drift_flutter/drift_flutter.dart';
import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/clock/clock.dart';
import '../core/config/env.dart';
import '../core/connectivity/connectivity_monitor.dart';
import '../core/data/app_database.dart';
import '../core/time/community_time.dart';
import '../features/alarms/data/noop_alarm_scheduler.dart';
import '../features/alarms/domain/alarm_scheduler.dart';
import '../features/announcements/data/announcements_repository_impl.dart';
import '../features/announcements/domain/announcements_repository.dart';
import '../features/auth/data/auth_repository_impl.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/auth/domain/auth_usecases.dart';
import '../features/auth/presentation/auth_cubit.dart';
import '../features/auth/presentation/login_cubit.dart';
import '../features/members/data/members_repository_impl.dart';
import '../features/members/domain/members_repository.dart';
import '../features/places/data/places_repository_impl.dart';
import '../features/places/domain/duty_resolver.dart';
import '../features/places/domain/place_duty.dart';
import '../features/places/domain/places_repository.dart';
import '../features/places/domain/watch_place_duties.dart';
import '../features/places/presentation/place_detail_cubit.dart';
import '../features/places/presentation/places_cubit.dart';
import '../features/schedule/data/schedule_repository_impl.dart';
import '../features/schedule/domain/schedule_repository.dart';
import '../features/sync/data/snapshot_local_source.dart';
import '../features/sync/data/sync_repository_impl.dart';
import '../features/sync/domain/sync_repository.dart';
import '../features/sync/domain/sync_usecases.dart';
import '../features/sync/presentation/sync_status_cubit.dart';

final sl = GetIt.instance;

/// Call after Supabase.initialize. Registration order: infrastructure, data, domain, presentation.
Future<void> configureDependencies() async {
  // infrastructure
  sl
    ..registerSingleton<Clock>(const SystemClock())
    ..registerSingleton<SupabaseClient>(Supabase.instance.client)
    ..registerSingleton<AppDatabase>(AppDatabase(driftDatabase(name: 'rond')))
    ..registerSingleton<ConnectivityMonitor>(ConnectivityPlusMonitor())
    ..registerSingleton<CommunityTime>(
      TimezoneCommunityTime(Env.defaultTimeZone),
    )
    ..registerSingleton<AlarmScheduler>(NoopAlarmScheduler());

  // data
  sl
    ..registerLazySingleton<SnapshotLocalSource>(
      () => SnapshotLocalSource(sl()),
    )
    ..registerLazySingleton<SyncRepository>(
      () => SyncRepositoryImpl(sl(), sl(), sl()),
    )
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(sl(), sl()),
    )
    ..registerLazySingleton<PlacesRepository>(() => PlacesRepositoryImpl(sl()))
    ..registerLazySingleton<MembersRepository>(
      () => MembersRepositoryImpl(sl()),
    )
    ..registerLazySingleton<ScheduleRepository>(
      () => ScheduleRepositoryImpl(sl(), sl()),
    )
    ..registerLazySingleton<AnnouncementsRepository>(
      () => AnnouncementsRepositoryImpl(sl()),
    );

  // domain
  sl
    ..registerLazySingleton<DutyResolver>(() => const DutyResolver())
    ..registerLazySingleton<PlaceDutyBuilder>(() => PlaceDutyBuilder(sl()))
    ..registerLazySingleton<SyncSnapshot>(() => SyncSnapshot(sl()))
    ..registerLazySingleton<WatchLastSynced>(() => WatchLastSynced(sl()))
    ..registerLazySingleton<SignIn>(() => SignIn(sl()))
    ..registerLazySingleton<SignOut>(() => SignOut(sl()))
    ..registerLazySingleton<WatchCurrentUser>(() => WatchCurrentUser(sl()))
    ..registerLazySingleton<WatchPlaceDuties>(
      () => WatchPlaceDuties(sl(), sl(), sl(), sl(), sl()),
    )
    ..registerLazySingleton<WatchPlaceDetail>(
      () => WatchPlaceDetail(sl(), sl()),
    );

  // presentation: app-wide singletons, per-screen factories
  sl
    ..registerLazySingleton<AuthCubit>(() => AuthCubit(sl(), sl()))
    ..registerLazySingleton<SyncStatusCubit>(
      () => SyncStatusCubit(sl(), sl(), sl()),
    )
    ..registerFactory<LoginCubit>(() => LoginCubit(sl(), sl()))
    ..registerFactory<PlacesCubit>(() => PlacesCubit(sl()))
    ..registerFactoryParam<PlaceDetailCubit, String, void>(
      (placeId, _) => PlaceDetailCubit(sl(), placeId),
    );
}
