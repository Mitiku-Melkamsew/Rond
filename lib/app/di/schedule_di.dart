import 'package:get_it/get_it.dart';

import '../../features/schedule/data/datasources/schedule_local_datasource.dart';
import '../../features/schedule/data/datasources/schedule_remote_datasource.dart';
import '../../features/schedule/data/repositories/schedule_repository_impl.dart';
import '../../features/schedule/domain/entities/affected_guard.dart';
import '../../features/schedule/domain/entities/night_view.dart';
import '../../features/schedule/domain/entities/overlap.dart';
import '../../features/schedule/domain/entities/rotation_generator.dart';
import '../../features/schedule/domain/entities/time_range.dart';
import '../../features/schedule/domain/repositories/schedule_repository.dart';
import '../../features/schedule/domain/usecases/apply_rotation.dart';
import '../../features/schedule/domain/usecases/delete_shift.dart';
import '../../features/schedule/domain/usecases/preview_rotation.dart';
import '../../features/schedule/domain/usecases/save_rotation_lineup.dart';
import '../../features/schedule/domain/usecases/save_shift.dart';
import '../../features/schedule/domain/usecases/watch_edit_shift_data.dart';
import '../../features/schedule/domain/usecases/watch_guard_picker.dart';
import '../../features/schedule/domain/usecases/watch_schedule_data.dart';
import '../../features/schedule/presentation/blocs/add_guard_bloc.dart';
import '../../features/schedule/presentation/blocs/edit_shift_bloc.dart';
import '../../features/schedule/presentation/blocs/rotation_preview_bloc.dart';
import '../../features/schedule/presentation/blocs/rotation_setup_bloc.dart';
import '../../features/schedule/presentation/blocs/schedule_bloc.dart';

void registerScheduleDependencies(GetIt sl) {
  sl
    ..registerLazySingleton<ScheduleLocalDataSource>(
      () => DriftScheduleLocalDataSource(sl()),
    )
    ..registerLazySingleton<ScheduleRemoteDataSource>(
      () => SupabaseScheduleRemoteDataSource(sl()),
    )
    ..registerLazySingleton<ScheduleRepository>(
      () => ScheduleRepositoryImpl(sl(), sl()),
    )
    ..registerLazySingleton<CoverageChecker>(() => const CoverageChecker())
    ..registerLazySingleton<OverlapChecker>(() => const OverlapChecker())
    ..registerLazySingleton<AffectedGuardsCalculator>(
      () => const AffectedGuardsCalculator(),
    )
    ..registerLazySingleton<RotationGenerator>(() => RotationGenerator(sl()))
    ..registerLazySingleton<NightViewBuilder>(
      () => NightViewBuilder(sl(), sl()),
    )
    ..registerLazySingleton<WatchScheduleData>(
      () => WatchScheduleData(sl(), sl(), sl()),
    )
    ..registerLazySingleton<WatchEditShiftData>(
      () => WatchEditShiftData(sl(), sl(), sl()),
    )
    ..registerLazySingleton<WatchGuardPicker>(
      () => WatchGuardPicker(sl(), sl()),
    )
    ..registerLazySingleton<SaveShift>(() => SaveShift(sl(), sl()))
    ..registerLazySingleton<DeleteShift>(() => DeleteShift(sl(), sl()))
    ..registerLazySingleton<PreviewRotation>(
      () => PreviewRotation(sl(), sl(), sl(), sl(), sl(), sl()),
    )
    ..registerLazySingleton<ApplyRotation>(() => ApplyRotation(sl(), sl()))
    ..registerLazySingleton<SaveRotationLineup>(() => SaveRotationLineup(sl()))
    ..registerFactory<ScheduleBloc>(() => ScheduleBloc(sl(), sl(), sl()))
    ..registerFactory<EditShiftBloc>(
      () => EditShiftBloc(sl(), sl(), sl(), sl(), sl(), sl(), sl()),
    )
    ..registerFactory<AddGuardBloc>(() => AddGuardBloc(sl()))
    ..registerFactory<RotationSetupBloc>(
      () => RotationSetupBloc(
        sl(),
        sl(),
        sl(),
        sl(),
        sl(),
        sl(),
        sl(),
        sl(),
        sl(),
        sl(),
      ),
    )
    ..registerFactory<RotationPreviewBloc>(
      () => RotationPreviewBloc(sl(), sl(), sl(), sl(), sl()),
    );
}
