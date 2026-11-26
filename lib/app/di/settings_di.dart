import 'package:get_it/get_it.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../features/settings/data/datasources/settings_local_datasource.dart';
import '../../features/settings/data/datasources/settings_remote_datasource.dart';
import '../../features/settings/data/repositories/settings_repository_impl.dart';
import '../../features/settings/domain/repositories/settings_repository.dart';
import '../../features/settings/domain/usecases/set_time_zone.dart';
import '../../features/settings/domain/usecases/watch_time_zone.dart';
import '../../features/settings/presentation/blocs/manage_dashboard_bloc.dart';
import '../../features/settings/presentation/blocs/time_zone_bloc.dart';

void registerSettingsDependencies(GetIt sl) {
  sl
    ..registerLazySingleton<SettingsLocalDataSource>(
      () => DriftSettingsLocalDataSource(sl()),
    )
    ..registerLazySingleton<SettingsRemoteDataSource>(
      () => SupabaseSettingsRemoteDataSource(sl()),
    )
    ..registerLazySingleton<SettingsRepository>(
      () => SettingsRepositoryImpl(sl(), sl()),
    )
    ..registerLazySingleton<WatchTimeZone>(() => WatchTimeZone(sl()))
    ..registerLazySingleton<SetTimeZone>(
      () => SetTimeZone(
        sl(),
        sl(),
        (z) => tz.timeZoneDatabase.locations.containsKey(z),
      ),
    )
    ..registerFactory<TimeZoneBloc>(() => TimeZoneBloc(sl(), sl()))
    ..registerFactory<ManageDashboardBloc>(() => ManageDashboardBloc(sl()));
}
