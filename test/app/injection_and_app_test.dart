import 'package:bloc_test/bloc_test.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/app/app.dart';
import 'package:rond/app/injection.dart';
import 'package:rond/core/connectivity/connectivity_monitor.dart';
import 'package:rond/core/data/app_database.dart';
import 'package:rond/core/l10n/app_strings.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/alarms/data/datasources/alarm_notification_datasource.dart';
import 'package:rond/features/alarms/domain/repositories/alarm_permissions.dart';
import 'package:rond/features/alarms/domain/usecases/watch_account.dart';
import 'package:rond/features/alarms/domain/usecases/watch_alarm_settings.dart';
import 'package:rond/features/alarms/domain/usecases/watch_my_shifts.dart';
import 'package:rond/features/alarms/presentation/blocs/alarm_guide_bloc.dart';
import 'package:rond/features/alarms/presentation/blocs/my_shifts_bloc.dart';
import 'package:rond/features/announcements/domain/usecases/delete_announcement.dart';
import 'package:rond/features/announcements/domain/usecases/post_announcement.dart';
import 'package:rond/features/announcements/domain/usecases/update_announcement.dart';
import 'package:rond/features/announcements/domain/usecases/watch_announcement_feed.dart';
import 'package:rond/features/announcements/domain/usecases/watch_announcements.dart';
import 'package:rond/features/announcements/presentation/blocs/announcement_form_bloc.dart';
import 'package:rond/features/announcements/presentation/blocs/news_bloc.dart';
import 'package:rond/features/auth/domain/entities/permissions.dart';
import 'package:rond/features/auth/domain/usecases/change_password.dart';
import 'package:rond/features/auth/domain/usecases/sign_in.dart';
import 'package:rond/features/auth/presentation/blocs/account_bloc.dart';
import 'package:rond/features/auth/presentation/blocs/auth_bloc.dart';
import 'package:rond/features/auth/presentation/blocs/auth_event.dart';
import 'package:rond/features/auth/presentation/blocs/auth_state.dart';
import 'package:rond/features/auth/presentation/blocs/login_bloc.dart';
import 'package:rond/features/auth/presentation/blocs/login_event.dart';
import 'package:rond/features/auth/presentation/blocs/login_state.dart';
import 'package:rond/features/members/domain/usecases/add_members.dart';
import 'package:rond/features/members/domain/usecases/count_upcoming_shifts.dart';
import 'package:rond/features/members/domain/usecases/create_user.dart';
import 'package:rond/features/members/domain/usecases/move_member.dart';
import 'package:rond/features/members/domain/usecases/remove_member.dart';
import 'package:rond/features/members/domain/usecases/reset_password.dart';
import 'package:rond/features/members/domain/usecases/set_user_active.dart';
import 'package:rond/features/members/domain/usecases/update_membership.dart';
import 'package:rond/features/members/domain/usecases/update_user.dart';
import 'package:rond/features/members/domain/usecases/watch_addable_users.dart';
import 'package:rond/features/members/domain/usecases/watch_members.dart';
import 'package:rond/features/members/domain/usecases/watch_user_admin_items.dart';
import 'package:rond/features/members/presentation/blocs/add_member_bloc.dart';
import 'package:rond/features/members/presentation/blocs/admin_users_bloc.dart';
import 'package:rond/features/members/presentation/blocs/members_bloc.dart';
import 'package:rond/features/members/presentation/blocs/user_form_bloc.dart';
import 'package:rond/features/places/domain/usecases/create_place.dart';
import 'package:rond/features/places/domain/usecases/delete_place.dart';
import 'package:rond/features/places/domain/usecases/delete_slot.dart';
import 'package:rond/features/places/domain/usecases/reorder_slots.dart';
import 'package:rond/features/places/domain/usecases/save_slot.dart';
import 'package:rond/features/places/domain/usecases/update_place.dart';
import 'package:rond/features/places/domain/usecases/watch_guard_home.dart';
import 'package:rond/features/places/domain/usecases/watch_manage_place_summary.dart';
import 'package:rond/features/places/domain/usecases/watch_place.dart';
import 'package:rond/features/places/domain/usecases/watch_place_admin_items.dart';
import 'package:rond/features/places/domain/usecases/watch_place_detail.dart';
import 'package:rond/features/places/domain/usecases/watch_place_duties.dart';
import 'package:rond/features/places/domain/usecases/watch_place_slots.dart';
import 'package:rond/features/places/domain/usecases/watch_places.dart';
import 'package:rond/features/places/presentation/blocs/admin_places_bloc.dart';
import 'package:rond/features/places/presentation/blocs/manage_place_bloc.dart';
import 'package:rond/features/places/presentation/blocs/place_detail_bloc.dart';
import 'package:rond/features/places/presentation/blocs/place_form_bloc.dart';
import 'package:rond/features/places/presentation/blocs/places_bloc.dart';
import 'package:rond/features/schedule/domain/usecases/apply_rotation.dart';
import 'package:rond/features/schedule/domain/usecases/delete_shift.dart';
import 'package:rond/features/schedule/domain/usecases/preview_rotation.dart';
import 'package:rond/features/schedule/domain/usecases/save_rotation_lineup.dart';
import 'package:rond/features/schedule/domain/usecases/save_shift.dart';
import 'package:rond/features/schedule/domain/usecases/watch_edit_shift_data.dart';
import 'package:rond/features/schedule/domain/usecases/watch_guard_picker.dart';
import 'package:rond/features/schedule/domain/usecases/watch_schedule_data.dart';
import 'package:rond/features/schedule/presentation/blocs/add_guard_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/edit_shift_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_preview_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_setup_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/schedule_bloc.dart';
import 'package:rond/features/settings/domain/repositories/settings_repository.dart';
import 'package:rond/features/settings/domain/usecases/set_time_zone.dart';
import 'package:rond/features/settings/domain/usecases/watch_time_zone.dart';
import 'package:rond/features/settings/presentation/blocs/manage_dashboard_bloc.dart';
import 'package:rond/features/settings/presentation/blocs/time_zone_bloc.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_bloc.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_event.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_state.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import 'package:timezone/data/latest.dart' as tzdata;

import '../helpers/fake_clock.dart';

class _MockSupabase extends Mock implements SupabaseClient {}

class _MockGoTrueClient extends Mock implements GoTrueClient {}

class _MockConnectivity extends Mock implements ConnectivityMonitor {}

class _MockAlarmPermissions extends Mock implements AlarmPermissions {}

class _MockAlarmApi extends Mock implements AlarmNotificationApi {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockSyncBloc extends MockBloc<SyncStatusEvent, SyncStatus>
    implements SyncStatusBloc {}

class _MockLoginBloc extends MockBloc<LoginEvent, LoginState>
    implements LoginBloc {}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test(
    'configureDependencies registers and resolves all 9 DI modules cleanly',
    () async {
      await sl.reset();
      final db = AppDatabase(NativeDatabase.memory());
      final supabase = _MockSupabase();
      final goTrue = _MockGoTrueClient();
      final connectivity = _MockConnectivity();
      final perms = _MockAlarmPermissions();
      final api = _MockAlarmApi();

      when(() => supabase.auth).thenReturn(goTrue);
      when(() => goTrue.currentSession).thenReturn(null);
      when(
        () => goTrue.onAuthStateChange,
      ).thenAnswer((_) => const Stream.empty());
      when(() => connectivity.isOnline).thenAnswer((_) async => false);
      when(
        () => connectivity.onChanged,
      ).thenAnswer((_) => const Stream.empty());
      when(() => api.initialize()).thenAnswer((_) async {});
      when(() => api.cancelAll()).thenAnswer((_) async {});

      await configureDependencies(
        database: db,
        supabaseClient: supabase,
        connectivity: connectivity,
        clock: FakeClock(DateTime.utc(2026, 11, 26, 10)),
        alarmPermissions: perms,
        notificationApi: api,
      );

      expect(
        await sl<SettingsRepository>().watchTimeZone().first,
        'Africa/Nairobi',
      );
      await db
          .into(db.appSettingsTable)
          .insertOnConflictUpdate(
            AppSettingsTableCompanion.insert(
              id: const Value(1),
              timeZone: 'Europe/London',
            ),
          );
      await db
          .into(db.syncStates)
          .insertOnConflictUpdate(
            const SyncStatesCompanion(id: Value(1), currentUserId: Value(null)),
          );
      await expectLater(
        sl<SettingsRepository>().watchTimeZone(),
        emitsThrough('Europe/London'),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(
        (sl<CommunityTime>() as TimezoneCommunityTime).zoneName,
        'Europe/London',
      );

      expect(sl<Permissions>(), isNotNull);
      expect(sl<SignIn>(), isNotNull);
      expect(sl<ChangePassword>(), isNotNull);
      expect(sl<AuthBloc>(), isNotNull);
      expect(sl<SyncStatusBloc>(), isNotNull);

      expect(sl<WatchMyShifts>(), isNotNull);
      expect(sl<WatchAlarmSettings>(), isNotNull);
      expect(sl<WatchAccount>(), isNotNull);
      final blocs = [
        sl<MyShiftsBloc>(),
        sl<AlarmGuideBloc>(),
        sl<NewsBloc>(),
        sl<AnnouncementFormBloc>(),
        sl<TimeZoneBloc>(),
        sl<ManageDashboardBloc>(),
        sl<PlacesBloc>(),
        sl<PlaceDetailBloc>(),
        sl<PlaceFormBloc>(),
        sl<AdminPlacesBloc>(),
        sl<ManagePlaceBloc>(),
        sl<MembersBloc>(),
        sl<AddMemberBloc>(),
        sl<AdminUsersBloc>(),
        sl<UserFormBloc>(),
        sl<ScheduleBloc>(),
        sl<EditShiftBloc>(),
        sl<AddGuardBloc>(),
        sl<RotationSetupBloc>(),
        sl<RotationPreviewBloc>(),
        sl<LoginBloc>(),
        sl<AccountBloc>(),
      ];

      expect(sl<WatchAnnouncements>(), isNotNull);
      expect(sl<WatchAnnouncementFeed>(), isNotNull);
      expect(sl<PostAnnouncement>(), isNotNull);
      expect(sl<UpdateAnnouncement>(), isNotNull);
      expect(sl<DeleteAnnouncement>(), isNotNull);
      expect(sl<WatchTimeZone>(), isNotNull);
      expect(await sl<SetTimeZone>()('Invalid/Zone'), isA<Err<void>>());
      expect(sl<WatchPlaceDuties>(), isNotNull);
      expect(sl<WatchGuardHome>(), isNotNull);
      expect(sl<WatchPlaceDetail>(), isNotNull);
      expect(sl<WatchPlaceAdminItems>(), isNotNull);
      expect(sl<WatchManagePlaceSummary>(), isNotNull);
      expect(sl<WatchPlaceSlots>(), isNotNull);
      expect(sl<WatchPlace>(), isNotNull);
      expect(sl<WatchPlaces>(), isNotNull);
      expect(sl<CreatePlace>(), isNotNull);
      expect(sl<UpdatePlace>(), isNotNull);
      expect(sl<DeletePlace>(), isNotNull);
      expect(sl<SaveSlot>(), isNotNull);
      expect(sl<DeleteSlot>(), isNotNull);
      expect(sl<ReorderSlots>(), isNotNull);
      expect(sl<WatchMembers>(), isNotNull);
      expect(sl<WatchAddableUsers>(), isNotNull);
      expect(sl<AddMembers>(), isNotNull);
      expect(sl<UpdateMembership>(), isNotNull);
      expect(sl<RemoveMember>(), isNotNull);
      expect(sl<MoveMember>(), isNotNull);
      expect(sl<CountUpcomingShifts>(), isNotNull);
      expect(sl<WatchUserAdminItems>(), isNotNull);
      expect(sl<CreateUser>(), isNotNull);
      expect(sl<UpdateUser>(), isNotNull);
      expect(sl<ResetPassword>(), isNotNull);
      expect(sl<SetUserActive>(), isNotNull);
      expect(sl<WatchScheduleData>(), isNotNull);
      expect(sl<WatchEditShiftData>(), isNotNull);
      expect(sl<WatchGuardPicker>(), isNotNull);
      expect(sl<SaveShift>(), isNotNull);
      expect(sl<DeleteShift>(), isNotNull);
      expect(sl<PreviewRotation>(), isNotNull);
      expect(sl<ApplyRotation>(), isNotNull);
      expect(sl<SaveRotationLineup>(), isNotNull);

      for (final b in blocs) {
        await b.close();
      }
      await sl<AuthBloc>().close();
      await sl<SyncStatusBloc>().close();
      await sl.reset();
      await db.close();
    },
  );

  testWidgets('RondApp renders login screen when unauthenticated', (
    tester,
  ) async {
    await sl.reset();
    final authBloc = _MockAuthBloc();
    final syncBloc = _MockSyncBloc();
    final loginBloc = _MockLoginBloc();
    when(() => authBloc.state).thenReturn(const Unauthenticated());
    when(() => syncBloc.state).thenReturn(const SyncStatus(isOnline: true));
    when(() => loginBloc.state).thenReturn(const LoginState());

    sl
      ..registerSingleton<Permissions>(const Permissions())
      ..registerSingleton<CommunityTime>(
        TimezoneCommunityTime('Africa/Nairobi'),
      )
      ..registerSingleton<AuthBloc>(authBloc)
      ..registerSingleton<SyncStatusBloc>(syncBloc)
      ..registerFactory<LoginBloc>(() => loginBloc);

    await tester.pumpWidget(const RondApp());
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.appName), findsOneWidget);
    await sl.reset();
  });
}
