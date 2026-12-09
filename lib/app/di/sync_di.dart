import 'package:get_it/get_it.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../core/time/community_time.dart';
import '../../features/sync/data/datasources/snapshot_local_datasource.dart';
import '../../features/sync/data/datasources/snapshot_remote_datasource.dart';
import '../../features/sync/data/repositories/sync_repository_impl.dart';
import '../../features/sync/domain/repositories/sync_repository.dart';
import '../../features/sync/domain/usecases/sync_snapshot.dart';
import '../../features/sync/domain/usecases/watch_last_synced.dart';
import '../../features/sync/presentation/blocs/sync_status_bloc.dart';

void registerSyncDependencies(GetIt sl) {
  sl
    ..registerLazySingleton<SnapshotRemoteDataSource>(
      () => SupabaseSnapshotRemoteDataSource(sl()),
    )
    ..registerLazySingleton<SnapshotLocalDataSource>(
      () => DriftSnapshotLocalDataSource(
        sl(),
        onTimeZone: (zone) {
          if (tz.timeZoneDatabase.locations.containsKey(zone)) {
            (sl<CommunityTime>() as TimezoneCommunityTime).zoneName = zone;
          }
        },
      ),
    )
    ..registerLazySingleton<SyncRepository>(
      () => SyncRepositoryImpl(
        sl(),
        sl(),
        authRemote: sl(),
        authLocal: sl(),
      ),
    )
    ..registerLazySingleton<SyncSnapshot>(() => SyncSnapshot(sl(), sl()))
    ..registerLazySingleton<WatchLastSynced>(() => WatchLastSynced(sl()))
    ..registerLazySingleton<SyncStatusBloc>(
      () => SyncStatusBloc(sl(), sl(), sl(), clock: sl()),
    );
}
