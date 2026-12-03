import 'package:get_it/get_it.dart';

import '../../features/places/data/datasources/places_local_datasource.dart';
import '../../features/places/data/datasources/places_remote_datasource.dart';
import '../../features/places/data/repositories/places_repository_impl.dart';
import '../../features/places/domain/entities/duty_resolver.dart';
import '../../features/places/domain/entities/place_duty.dart';
import '../../features/places/domain/repositories/places_repository.dart';
import '../../features/places/domain/usecases/create_place.dart';
import '../../features/places/domain/usecases/delete_place.dart';
import '../../features/places/domain/usecases/delete_slot.dart';
import '../../features/places/domain/usecases/reorder_slots.dart';
import '../../features/places/domain/usecases/save_slot.dart';
import '../../features/places/domain/usecases/update_place.dart';
import '../../features/places/domain/usecases/watch_guard_home.dart';
import '../../features/places/domain/usecases/watch_manage_place_summary.dart';
import '../../features/places/domain/usecases/watch_place.dart';
import '../../features/places/domain/usecases/watch_place_admin_items.dart';
import '../../features/places/domain/usecases/watch_place_detail.dart';
import '../../features/places/domain/usecases/watch_place_duties.dart';
import '../../features/places/domain/usecases/watch_place_slots.dart';
import '../../features/places/domain/usecases/watch_places.dart';
import '../../features/places/presentation/blocs/manage_place_bloc.dart';
import '../../features/places/presentation/blocs/place_detail_bloc.dart';
import '../../features/places/presentation/blocs/place_form_bloc.dart';
import '../../features/places/presentation/blocs/places_bloc.dart';

void registerPlacesDependencies(GetIt sl) {
  sl
    ..registerLazySingleton<PlacesLocalDataSource>(
      () => DriftPlacesLocalDataSource(sl()),
    )
    ..registerLazySingleton<PlacesRemoteDataSource>(
      () => SupabasePlacesRemoteDataSource(sl()),
    )
    ..registerLazySingleton<PlacesRepository>(
      () => PlacesRepositoryImpl(sl(), sl()),
    )
    ..registerLazySingleton<DutyResolver>(() => const DutyResolver())
    ..registerLazySingleton<PlaceDutyBuilder>(
      () => PlaceDutyBuilder(sl(), time: sl()),
    )
    ..registerLazySingleton<WatchPlaceDuties>(
      () => WatchPlaceDuties(sl(), sl(), sl(), sl(), sl()),
    )
    ..registerLazySingleton<WatchGuardHome>(
      () => WatchGuardHome(sl(), sl(), sl(), sl(), sl(), sl(), sl()),
    )
    ..registerLazySingleton<WatchPlaceDetail>(
      () => WatchPlaceDetail(sl(), sl(), watchSummary: sl()),
    )
    ..registerLazySingleton<WatchPlaceAdminItems>(
      () => WatchPlaceAdminItems(sl(), sl(), sl(), sl(), sl()),
    )
    ..registerLazySingleton<WatchManagePlaceSummary>(
      () => WatchManagePlaceSummary(sl(), sl(), sl(), sl(), sl()),
    )
    ..registerLazySingleton<WatchPlaceSlots>(() => WatchPlaceSlots(sl()))
    ..registerLazySingleton<WatchPlace>(() => WatchPlace(sl()))
    ..registerLazySingleton<WatchPlaces>(() => WatchPlaces(sl()))
    ..registerLazySingleton<CreatePlace>(() => CreatePlace(sl(), sl()))
    ..registerLazySingleton<UpdatePlace>(() => UpdatePlace(sl(), sl()))
    ..registerLazySingleton<DeletePlace>(() => DeletePlace(sl(), sl()))
    ..registerLazySingleton<SaveSlot>(() => SaveSlot(sl(), sl()))
    ..registerLazySingleton<DeleteSlot>(() => DeleteSlot(sl(), sl()))
    ..registerLazySingleton<ReorderSlots>(() => ReorderSlots(sl(), sl()))
    ..registerFactory<PlacesBloc>(
      () => PlacesBloc(
        sl(),
        sl(),
        saveAlarmSettings: sl(),
        toggleShiftAlarm: sl(),
        settingsRepo: sl(),
        alarmPermissions: sl(),
      ),
    )
    ..registerFactory<PlaceDetailBloc>(() => PlaceDetailBloc(sl()))
    ..registerFactory<PlaceFormBloc>(() => PlaceFormBloc(sl()))
    ..registerFactory<ManagePlaceBloc>(() => ManagePlaceBloc(sl(), sl(), sl()));
}
