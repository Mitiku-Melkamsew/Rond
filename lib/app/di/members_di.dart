import 'package:get_it/get_it.dart';

import '../../features/members/data/datasources/members_local_datasource.dart';
import '../../features/members/data/datasources/members_remote_datasource.dart';
import '../../features/members/data/repositories/members_repository_impl.dart';
import '../../features/members/domain/repositories/members_repository.dart';
import '../../features/members/domain/usecases/add_members.dart';
import '../../features/members/domain/usecases/count_upcoming_shifts.dart';
import '../../features/members/domain/usecases/create_user.dart';
import '../../features/members/domain/usecases/move_member.dart';
import '../../features/members/domain/usecases/remove_member.dart';
import '../../features/members/domain/usecases/reset_password.dart';
import '../../features/members/domain/usecases/set_user_active.dart';
import '../../features/members/domain/usecases/set_user_availability.dart';
import '../../features/members/domain/usecases/update_membership.dart';
import '../../features/members/domain/usecases/update_user.dart';
import '../../features/members/domain/usecases/watch_addable_users.dart';
import '../../features/members/domain/usecases/watch_members.dart';
import '../../features/members/domain/usecases/watch_placed_user_ids.dart';
import '../../features/members/domain/usecases/watch_user_admin_items.dart';
import '../../features/members/presentation/blocs/add_member_bloc.dart';
import '../../features/members/presentation/blocs/admin_users_bloc.dart';
import '../../features/members/presentation/blocs/members_bloc.dart';
import '../../features/members/presentation/blocs/user_form_bloc.dart';

void registerMembersDependencies(GetIt sl) {
  sl
    ..registerLazySingleton<MembersLocalDataSource>(
      () => DriftMembersLocalDataSource(sl()),
    )
    ..registerLazySingleton<MembersRemoteDataSource>(
      () => SupabaseMembersRemoteDataSource(sl()),
    )
    ..registerLazySingleton<MembersRepository>(
      () => MembersRepositoryImpl(sl(), sl()),
    )
    ..registerLazySingleton<WatchMembers>(() => WatchMembers(sl(), sl()))
    ..registerLazySingleton<WatchAddableUsers>(() => WatchAddableUsers(sl()))
    ..registerLazySingleton<WatchPlacedUserIds>(() => WatchPlacedUserIds(sl()))
    ..registerLazySingleton<AddMembers>(() => AddMembers(sl(), sl()))
    ..registerLazySingleton<UpdateMembership>(
      () => UpdateMembership(sl(), sl()),
    )
    ..registerLazySingleton<RemoveMember>(() => RemoveMember(sl(), sl()))
    ..registerLazySingleton<MoveMember>(() => MoveMember(sl(), sl()))
    ..registerLazySingleton<CountUpcomingShifts>(
      () => CountUpcomingShifts(sl(), sl()),
    )
    ..registerLazySingleton<WatchUserAdminItems>(
      () => WatchUserAdminItems(sl(), sl(), sl(), sl()),
    )
    ..registerLazySingleton<CreateUser>(() => CreateUser(sl(), sl()))
    ..registerLazySingleton<UpdateUser>(() => UpdateUser(sl(), sl()))
    ..registerLazySingleton<ResetPassword>(() => ResetPassword(sl()))
    ..registerLazySingleton<SetUserActive>(() => SetUserActive(sl(), sl()))
    ..registerLazySingleton<SetUserAvailability>(
      () => SetUserAvailability(sl(), sl()),
    )
    ..registerFactory<MembersBloc>(
      () =>
          MembersBloc(sl(), sl(), sl(), sl(), sl(), setUserAvailability: sl()),
    )
    ..registerFactory<AddMemberBloc>(
      () => AddMemberBloc(sl(), sl(), sl<WatchPlacedUserIds>()),
    )
    ..registerFactory<AdminUsersBloc>(
      () => AdminUsersBloc(sl(), sl(), sl(), sl()),
    )
    ..registerFactory<UserFormBloc>(
      () => UserFormBloc(sl(), sl(), watchAddableUsers: sl(), addMembers: sl()),
    );
}
