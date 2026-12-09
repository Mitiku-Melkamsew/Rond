import 'package:get_it/get_it.dart';

import '../../features/alarms/domain/repositories/alarm_scheduler.dart';
import '../../features/auth/data/datasources/auth_local_datasource.dart';
import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/entities/permissions.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/change_password.dart';
import '../../features/auth/domain/usecases/set_my_availability.dart';
import '../../features/auth/domain/usecases/sign_in.dart';
import '../../features/auth/domain/usecases/sign_out.dart';
import '../../features/auth/domain/usecases/update_profile.dart';
import '../../features/auth/domain/usecases/watch_current_user.dart';
import '../../features/auth/presentation/blocs/account_bloc.dart';
import '../../features/auth/presentation/blocs/auth_bloc.dart';
import '../../features/auth/presentation/blocs/login_bloc.dart';

void registerAuthDependencies(GetIt sl) {
  sl
    ..registerLazySingleton<AuthRemoteDataSource>(
      () => SupabaseAuthRemoteDataSource(sl()),
    )
    ..registerLazySingleton<AuthLocalDataSource>(
      () => DriftAuthLocalDataSource(sl()),
    )
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(
        sl(),
        sl(),
        onSignOut: () => sl<AlarmScheduler>().cancelAll(),
        clock: sl(),
      ),
    )
    ..registerLazySingleton<Permissions>(() => const Permissions())
    ..registerLazySingleton<SignIn>(() => SignIn(sl()))
    ..registerLazySingleton<SignOut>(() => SignOut(sl()))
    ..registerLazySingleton<WatchCurrentUser>(() => WatchCurrentUser(sl()))
    ..registerLazySingleton<ChangePassword>(() => ChangePassword(sl()))
    ..registerLazySingleton<UpdateProfile>(() => UpdateProfile(sl()))
    ..registerLazySingleton<SetMyAvailability>(() => SetMyAvailability(sl()))
    ..registerLazySingleton<AuthBloc>(() => AuthBloc(sl(), sl(), sl()))
    ..registerFactory<LoginBloc>(() => LoginBloc(sl(), sl(), sl()))
    ..registerFactory<AccountBloc>(
      () => AccountBloc(sl(), sl(), sl(), sl(), sl(), sl()),
    );
}
