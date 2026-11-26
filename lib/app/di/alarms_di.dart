import 'package:get_it/get_it.dart';

import '../../features/alarms/data/datasources/alarm_notification_datasource.dart';
import '../../features/alarms/data/datasources/alarm_permissions_datasource.dart';
import '../../features/alarms/data/datasources/alarm_settings_local_datasource.dart';
import '../../features/alarms/data/repositories/alarm_settings_repository_impl.dart';
import '../../features/alarms/data/repositories/local_notification_alarm_scheduler.dart';
import '../../features/alarms/domain/entities/alarm_planner.dart';
import '../../features/alarms/domain/repositories/alarm_permissions.dart';
import '../../features/alarms/domain/repositories/alarm_scheduler.dart';
import '../../features/alarms/domain/repositories/alarm_settings_repository.dart';
import '../../features/alarms/domain/usecases/reschedule_alarms.dart';
import '../../features/alarms/domain/usecases/save_alarm_settings.dart';
import '../../features/alarms/domain/usecases/schedule_test_alarm.dart';
import '../../features/alarms/domain/usecases/toggle_shift_alarm.dart';
import '../../features/alarms/domain/usecases/watch_account.dart';
import '../../features/alarms/domain/usecases/watch_alarm_settings.dart';
import '../../features/alarms/domain/usecases/watch_my_shifts.dart';
import '../../features/alarms/presentation/blocs/alarm_guide_bloc.dart';
import '../../features/alarms/presentation/blocs/my_shifts_bloc.dart';

void registerAlarmsDependencies(
  GetIt sl, {
  AlarmPermissions? alarmPermissions,
  AlarmNotificationApi? notificationApi,
}) {
  sl
    ..registerSingleton<AlarmPermissions>(
      alarmPermissions ?? const DeviceAlarmPermissions(),
    )
    ..registerSingleton<AlarmScheduler>(
      LocalNotificationAlarmScheduler(
        notificationApi ?? FlutterLocalAlarmNotificationApi(),
        clock: sl(),
      ),
    )
    ..registerLazySingleton<AlarmSettingsLocalDataSource>(
      () => DriftAlarmSettingsLocalDataSource(sl()),
    )
    ..registerLazySingleton<AlarmSettingsRepository>(
      () => AlarmSettingsRepositoryImpl(sl()),
    )
    ..registerLazySingleton<AlarmPlanner>(() => const AlarmPlanner())
    ..registerLazySingleton<RescheduleAlarms>(
      () => RescheduleAlarms(sl(), sl(), sl(), sl(), sl(), sl(), sl(), sl()),
    )
    ..registerLazySingleton<WatchMyShifts>(
      () => WatchMyShifts(sl(), sl(), sl(), sl(), sl(), members: sl()),
    )
    ..registerLazySingleton<WatchAlarmSettings>(() => WatchAlarmSettings(sl()))
    ..registerLazySingleton<SaveAlarmSettings>(
      () => SaveAlarmSettings(sl(), sl()),
    )
    ..registerLazySingleton<ToggleShiftAlarm>(
      () => ToggleShiftAlarm(sl(), sl()),
    )
    ..registerLazySingleton<WatchAccount>(() => WatchAccount(sl(), sl()))
    ..registerLazySingleton<ScheduleTestAlarm>(
      () => ScheduleTestAlarm(sl(), sl()),
    )
    ..registerFactory<MyShiftsBloc>(() => MyShiftsBloc(sl(), sl(), sl(), sl()))
    ..registerFactory<AlarmGuideBloc>(() => AlarmGuideBloc(sl(), sl()));
}
