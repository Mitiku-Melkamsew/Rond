import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/app/injection.dart';
import 'package:rond/app/router.dart';
import 'package:rond/core/l10n/app_strings.dart';
import 'package:rond/core/theme/app_theme.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/alarms/domain/entities/account_data.dart';
import 'package:rond/features/alarms/domain/entities/alarm_permission_status.dart';
import 'package:rond/features/alarms/domain/entities/alarm_settings_data.dart';
import 'package:rond/features/alarms/domain/repositories/alarm_permissions.dart';
import 'package:rond/features/alarms/domain/usecases/save_alarm_settings.dart';
import 'package:rond/features/alarms/domain/usecases/schedule_test_alarm.dart';
import 'package:rond/features/alarms/domain/usecases/toggle_shift_alarm.dart';
import 'package:rond/features/alarms/domain/usecases/watch_account.dart';
import 'package:rond/features/alarms/domain/usecases/watch_alarm_settings.dart';
import 'package:rond/features/alarms/domain/usecases/watch_my_shifts.dart';
import 'package:rond/features/alarms/presentation/blocs/alarm_guide_bloc.dart';
import 'package:rond/features/alarms/presentation/blocs/my_shifts_bloc.dart';
import 'package:rond/features/announcements/domain/usecases/delete_announcement.dart';
import 'package:rond/features/announcements/domain/usecases/post_announcement.dart';
import 'package:rond/features/announcements/domain/usecases/update_announcement.dart';
import 'package:rond/features/announcements/domain/usecases/watch_announcement_feed.dart';
import 'package:rond/features/announcements/presentation/blocs/announcement_form_bloc.dart';
import 'package:rond/features/announcements/presentation/blocs/news_bloc.dart';
import 'package:rond/features/auth/domain/entities/current_user.dart';
import 'package:rond/features/auth/domain/entities/permissions.dart';
import 'package:rond/features/auth/domain/usecases/change_password.dart';
import 'package:rond/features/auth/presentation/blocs/account_bloc.dart';
import 'package:rond/features/auth/presentation/blocs/auth_bloc.dart';
import 'package:rond/features/auth/presentation/blocs/auth_event.dart';
import 'package:rond/features/auth/presentation/blocs/auth_state.dart';
import 'package:rond/features/auth/presentation/blocs/login_bloc.dart';
import 'package:rond/features/auth/presentation/blocs/login_event.dart';
import 'package:rond/features/auth/presentation/blocs/login_state.dart';
import 'package:rond/features/members/domain/entities/member_item.dart';
import 'package:rond/features/members/domain/usecases/add_members.dart';
import 'package:rond/features/members/domain/usecases/count_upcoming_shifts.dart';
import 'package:rond/features/members/domain/usecases/create_user.dart';
import 'package:rond/features/members/domain/usecases/move_member.dart';
import 'package:rond/features/members/domain/usecases/remove_member.dart';
import 'package:rond/features/members/domain/usecases/reset_password.dart';
import 'package:rond/features/members/domain/usecases/set_user_active.dart';
import 'package:rond/features/members/domain/usecases/set_user_availability.dart';
import 'package:rond/features/members/domain/usecases/update_membership.dart';
import 'package:rond/features/members/domain/usecases/update_user.dart';
import 'package:rond/features/members/domain/usecases/watch_addable_users.dart';
import 'package:rond/features/members/domain/usecases/watch_members.dart';
import 'package:rond/features/members/domain/usecases/watch_user_admin_items.dart';
import 'package:rond/features/members/presentation/blocs/add_member_bloc.dart';
import 'package:rond/features/members/presentation/blocs/admin_users_bloc.dart';
import 'package:rond/features/members/presentation/blocs/members_bloc.dart';
import 'package:rond/features/members/presentation/blocs/user_form_bloc.dart';
import 'package:rond/features/places/domain/entities/guard_home_data.dart';
import 'package:rond/features/places/domain/entities/place.dart';
import 'package:rond/features/places/domain/usecases/create_place.dart';
import 'package:rond/features/places/domain/usecases/delete_place.dart';
import 'package:rond/features/places/domain/usecases/delete_slot.dart';
import 'package:rond/features/places/domain/usecases/reorder_slots.dart';
import 'package:rond/features/places/domain/usecases/replace_slots.dart';
import 'package:rond/features/places/domain/usecases/save_slot.dart';
import 'package:rond/features/places/domain/usecases/update_place.dart';
import 'package:rond/features/places/domain/usecases/watch_guard_home.dart';
import 'package:rond/features/places/domain/usecases/watch_manage_place_summary.dart';
import 'package:rond/features/places/domain/usecases/watch_place.dart';
import 'package:rond/features/places/domain/usecases/watch_place_admin_items.dart';
import 'package:rond/features/places/domain/usecases/watch_place_duties.dart';
import 'package:rond/features/places/domain/usecases/watch_place_slots.dart';
import 'package:rond/features/places/domain/usecases/watch_places.dart';
import 'package:rond/features/places/presentation/blocs/manage_place_bloc.dart';
import 'package:rond/features/places/presentation/blocs/place_form_bloc.dart';
import 'package:rond/features/places/presentation/blocs/places_bloc.dart';
import 'package:rond/features/schedule/domain/entities/night_view.dart';
import 'package:rond/features/schedule/domain/entities/rotation_preview.dart';
import 'package:rond/features/schedule/domain/entities/time_range.dart';
import 'package:rond/features/schedule/domain/usecases/save_rotation_lineup.dart';
import 'package:rond/features/schedule/domain/usecases/watch_schedule_data.dart';
import 'package:rond/features/schedule/presentation/blocs/edit_shift_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/edit_shift_event.dart';
import 'package:rond/features/schedule/presentation/blocs/edit_shift_state.dart';
import 'package:rond/features/schedule/presentation/blocs/night_editor_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/night_editor_event.dart';
import 'package:rond/features/schedule/presentation/blocs/night_editor_state.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_preview_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_preview_event.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_preview_state.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_setup_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/schedule_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/schedule_event.dart';
import 'package:rond/features/schedule/presentation/blocs/schedule_state.dart';
import 'package:rond/features/schedule/presentation/pages/night_editor_page.dart';
import 'package:rond/features/settings/domain/usecases/set_time_zone.dart';
import 'package:rond/features/settings/domain/usecases/watch_time_zone.dart';
import 'package:rond/features/settings/presentation/blocs/manage_dashboard_bloc.dart';
import 'package:rond/features/settings/presentation/blocs/time_zone_bloc.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_bloc.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_event.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_state.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import '../helpers/fake_clock.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockSyncBloc extends MockBloc<SyncStatusEvent, SyncStatus>
    implements SyncStatusBloc {}

class _MockLoginBloc extends MockBloc<LoginEvent, LoginState>
    implements LoginBloc {}

class _MockScheduleBloc extends MockBloc<ScheduleEvent, ScheduleState>
    implements ScheduleBloc {}

class _MockEditShiftBloc extends MockBloc<EditShiftEvent, EditShiftState>
    implements EditShiftBloc {}

class _MockPreviewBloc
    extends MockBloc<RotationPreviewEvent, RotationPreviewState>
    implements RotationPreviewBloc {}

class _MockNightEditorBloc extends MockBloc<NightEditorEvent, NightEditorState>
    implements NightEditorBloc {}

class _MockWatchDuties extends Mock implements WatchPlaceDuties {}

class _MockWatchHome extends Mock implements WatchGuardHome {}

class _MockWatchMyShifts extends Mock implements WatchMyShifts {}

class _MockWatchAlarms extends Mock implements WatchAlarmSettings {}

class _MockSaveAlarms extends Mock implements SaveAlarmSettings {}

class _MockToggleShift extends Mock implements ToggleShiftAlarm {}

class _MockWatchFeed extends Mock implements WatchAnnouncementFeed {}

class _MockDelNews extends Mock implements DeleteAnnouncement {}

class _MockWatchAccount extends Mock implements WatchAccount {}

class _MockChangePw extends Mock implements ChangePassword {}

class _MockAlarmPerms extends Mock implements AlarmPermissions {}

class _MockTestAlarm extends Mock implements ScheduleTestAlarm {}

class _MockWatchPlaceAdmin extends Mock implements WatchPlaceAdminItems {}

class _MockWatchUserAdmin extends Mock implements WatchUserAdminItems {}

class _MockWatchTz extends Mock implements WatchTimeZone {}

class _MockSetTz extends Mock implements SetTimeZone {}

class _MockWatchSummary extends Mock implements WatchManagePlaceSummary {}

class _MockWatchPlace extends Mock implements WatchPlace {}

class _MockWatchSlots extends Mock implements WatchPlaceSlots {}

class _MockWatchPlaces extends Mock implements WatchPlaces {}

class _MockWatchMembers extends Mock implements WatchMembers {}

class _MockWatchAddable extends Mock implements WatchAddableUsers {}

class _MockWatchSched extends Mock implements WatchScheduleData {}

class _MockCreatePlace extends Mock implements CreatePlace {}

class _MockUpdatePlace extends Mock implements UpdatePlace {}

class _MockDeletePlace extends Mock implements DeletePlace {}

class _MockSaveSlot extends Mock implements SaveSlot {}

class _MockDeleteSlot extends Mock implements DeleteSlot {}

class _MockReplaceSlots extends Mock implements ReplaceSlots {}

class _MockReorderSlots extends Mock implements ReorderSlots {}

class _MockSaveLineup extends Mock implements SaveRotationLineup {}

class _MockCreateUser extends Mock implements CreateUser {}

class _MockUpdateUser extends Mock implements UpdateUser {}

class _MockResetPw extends Mock implements ResetPassword {}

class _MockSetActive extends Mock implements SetUserActive {}

class _MockSetAvailability extends Mock implements SetUserAvailability {}

class _MockAddMembers extends Mock implements AddMembers {}

class _MockUpdateMem extends Mock implements UpdateMembership {}

class _MockMoveMem extends Mock implements MoveMember {}

class _MockRemoveMem extends Mock implements RemoveMember {}

class _MockCountShifts extends Mock implements CountUpcomingShifts {}

class _MockPostNews extends Mock implements PostAnnouncement {}

class _MockUpdateNews extends Mock implements UpdateAnnouncement {}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  testWidgets(
    'NFR-MNT-1 buildRouter & HomeShell cover AuthUnknown splash, StreamListenable transitions, coordinator redirects, and all route builders',
    (tester) async {
      await sl.reset();
      final authCtrl = StreamController<AuthState>.broadcast();
      addTearDown(authCtrl.close);
      final authBloc = _MockAuthBloc();
      final syncBloc = _MockSyncBloc();
      final time = TimezoneCommunityTime('Africa/Nairobi');
      final clock = FakeClock(DateTime.utc(2026, 11, 26, 10));
      final nights = NightViewBuilder(const CoverageChecker(), time);

      const admin = CurrentUser(
        id: 'ga',
        name: 'Admin',
        phone: '0911',
        isGeneralAdmin: true,
        coordinatorPlaceIds: {},
      );
      const coord = CurrentUser(
        id: 'co',
        name: 'Coord',
        phone: '0922',
        isGeneralAdmin: false,
        coordinatorPlaceIds: {'p1'},
      );

      whenListen(authBloc, authCtrl.stream, initialState: const AuthUnknown());
      when(() => syncBloc.state).thenReturn(const SyncStatus(isOnline: true));

      final loginBloc = _MockLoginBloc();
      when(() => loginBloc.state).thenReturn(const LoginState());
      final watchDuties = _MockWatchDuties();
      when(() => watchDuties()).thenAnswer((_) => Stream.value(const []));
      final watchHome = _MockWatchHome();
      when(() => watchHome()).thenAnswer(
        (_) => Stream.value(
          const GuardHomeData(
            todayShift: null,
            todayCompanions: [],
            otherPlacesSameShiftToday: [],
            upcomingShifts: [],
          ),
        ),
      );
      final watchMyShifts = _MockWatchMyShifts();
      when(() => watchMyShifts()).thenAnswer((_) => Stream.value(const []));
      final watchAlarms = _MockWatchAlarms();
      when(
        () => watchAlarms(),
      ).thenAnswer((_) => Stream.value(const AlarmSettingsData()));
      final watchFeed = _MockWatchFeed();
      when(() => watchFeed()).thenAnswer((_) => Stream.value(const []));
      final watchAccount = _MockWatchAccount();
      when(() => watchAccount()).thenAnswer(
        (_) => Stream.value(const AccountData(admin, AlarmSettingsData())),
      );
      final alarmPerms = _MockAlarmPerms();
      when(() => alarmPerms.checkStatus()).thenAnswer(
        (_) async => const AlarmPermissionStatus(
          exactAlarm: true,
          notifications: true,
          batteryUnrestricted: true,
        ),
      );
      final watchPlaceAdmin = _MockWatchPlaceAdmin();
      when(() => watchPlaceAdmin()).thenAnswer((_) => Stream.value(const []));
      final watchUserAdmin = _MockWatchUserAdmin();
      when(() => watchUserAdmin()).thenAnswer((_) => Stream.value(const []));
      final watchTz = _MockWatchTz();
      when(() => watchTz()).thenAnswer((_) => Stream.value('Africa/Nairobi'));
      final watchSummary = _MockWatchSummary();
      when(() => watchSummary(any())).thenAnswer((_) => Stream.value(null));
      final watchPlace = _MockWatchPlace();
      when(
        () => watchPlace(any()),
      ).thenAnswer((_) => Stream.value(Place(id: 'p1', name: 'Market')));
      final watchPlaces = _MockWatchPlaces();
      when(
        () => watchPlaces(),
      ).thenAnswer((_) => Stream.value([Place(id: 'p1', name: 'Market')]));
      final watchSlots = _MockWatchSlots();
      when(() => watchSlots(any())).thenAnswer((_) => Stream.value(const []));
      final watchMembers = _MockWatchMembers();
      when(
        () => watchMembers(any()),
      ).thenAnswer((_) => Stream.value(const MembersData([], [])));
      final watchAddable = _MockWatchAddable();
      when(() => watchAddable(any())).thenAnswer((_) => Stream.value(const []));
      final watchSched = _MockWatchSched();
      when(() => watchSched(any())).thenAnswer((_) => Stream.value(null));
      final schedBloc = _MockScheduleBloc();
      when(
        () => schedBloc.state,
      ).thenReturn(ScheduleState(night: DateTime.utc(2026, 11, 26)));
      final editShiftBloc = _MockEditShiftBloc();
      when(() => editShiftBloc.state).thenReturn(const EditShiftState());
      final previewBloc = _MockPreviewBloc();
      when(() => previewBloc.state).thenReturn(
        RotationPreviewState(
          loading: false,
          preview: RotationPreview(
            placeName: 'Market',
            nights: const [],
            shifts: const [],
            beforeShifts: const [],
            usersById: const {},
            from: DateTime.utc(2026, 11, 26),
            to: DateTime.utc(2026, 12, 26),
            changedCount: 0,
            uncoveredCount: 0,
          ),
        ),
      );

      sl
        ..registerSingleton<Permissions>(const Permissions())
        ..registerSingleton<WatchPlaces>(watchPlaces)
        ..registerFactory<LoginBloc>(() => loginBloc)
        ..registerFactory<PlacesBloc>(() => PlacesBloc(watchDuties, watchHome))
        ..registerFactory<MyShiftsBloc>(
          () => MyShiftsBloc(
            watchMyShifts,
            watchAlarms,
            _MockSaveAlarms(),
            _MockToggleShift(),
          ),
        )
        ..registerFactory<NewsBloc>(() => NewsBloc(watchFeed, _MockDelNews()))
        ..registerFactory<AccountBloc>(
          () => AccountBloc(watchAccount, _MockSaveAlarms(), _MockChangePw()),
        )
        ..registerFactory<AlarmGuideBloc>(
          () => AlarmGuideBloc(alarmPerms, _MockTestAlarm()),
        )
        ..registerFactory<ManageDashboardBloc>(
          () => ManageDashboardBloc(watchPlaceAdmin),
        )
        ..registerFactory<ManagePlaceBloc>(
          () => ManagePlaceBloc(
            watchSummary,
            _MockUpdatePlace(),
            _MockDeletePlace(),
          ),
        )
        ..registerFactory<PlaceFormBloc>(
          () => PlaceFormBloc(_MockCreatePlace()),
        )
        ..registerFactory<AdminUsersBloc>(
          () => AdminUsersBloc(
            watchUserAdmin,
            _MockResetPw(),
            _MockSetActive(),
            _MockSetAvailability(),
          ),
        )
        ..registerFactory<UserFormBloc>(
          () => UserFormBloc(_MockCreateUser(), _MockUpdateUser()),
        )
        ..registerFactory<MembersBloc>(
          () => MembersBloc(
            watchMembers,
            _MockMoveMem(),
            _MockUpdateMem(),
            _MockRemoveMem(),
            _MockCountShifts(),
          ),
        )
        ..registerFactory<AddMemberBloc>(
          () => AddMemberBloc(watchAddable, _MockAddMembers()),
        )
        ..registerFactory<TimeZoneBloc>(
          () => TimeZoneBloc(watchTz, _MockSetTz()),
        )
        ..registerFactory<AnnouncementFormBloc>(
          () => AnnouncementFormBloc(
            watchPlace,
            _MockPostNews(),
            _MockUpdateNews(),
          ),
        )
        ..registerFactory<ScheduleBloc>(() => schedBloc)
        ..registerFactory<EditShiftBloc>(() => editShiftBloc)
        ..registerFactory<RotationSetupBloc>(
          () => RotationSetupBloc(
            watchPlace,
            watchSlots,
            watchMembers,
            watchSched,
            _MockSaveSlot(),
            _MockDeleteSlot(),
            _MockReplaceSlots(),
            _MockReorderSlots(),
            _MockSaveLineup(),
            nights,
            clock,
          ),
        )
        ..registerFactory<RotationPreviewBloc>(() => previewBloc)
        ..registerFactoryParam<NightEditorBloc, String, DateTime>((
          placeId,
          night,
        ) {
          final b = _MockNightEditorBloc();
          when(
            () => b.state,
          ).thenReturn(NightEditorState(placeId: placeId, night: night));
          return b;
        });

      final router = buildRouter(authBloc);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>.value(value: authBloc),
            BlocProvider<SyncStatusBloc>.value(value: syncBloc),
          ],
          child: RepositoryProvider<CommunityTime>.value(
            value: time,
            child: MaterialApp.router(
              theme: buildAppTheme(),
              routerConfig: router,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Coordinator is redirected from GA-only routes and uncoordinated places to /places.
      when(() => authBloc.state).thenReturn(const Authenticated(coord));
      authCtrl.add(const Authenticated(coord));
      await tester.pumpAndSettle();
      router.go('/manage/users');
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.tonight), findsWidgets);

      router.go('/manage/place/p2');
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.tonight), findsWidgets);

      // General admin visits HomeShell tabs & every route builder cleanly.
      when(() => authBloc.state).thenReturn(const Authenticated(admin));
      authCtrl.add(const Authenticated(admin));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.myShifts));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.news));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.tonight).last);
      await tester.pumpAndSettle();

      for (final path in [
        '/account',
        '/alarm-guide',
        '/affected',
        '/announcement/edit',
        '/manage/place/p1',
        '/manage/place/p1/schedule',
        '/manage/place/p1/members',
        '/manage/place/p1/members/add',
        '/manage/place/p1/rotation',
        '/manage/place/p1/announcement',
        '/manage/places/add',
        '/manage/users',
        '/manage/users/add',
        '/manage/time-zone',
      ]) {
        router.go(path);
        await tester.pump();
      }
      router.go('/manage/place/p1/rotation/preview', extra: const {'u1': 0});
      await tester.pump();
      router.go('/manage/place/p1/night?date=2026-12-02');
      await tester.pumpAndSettle();
      expect(
        tester.widget<NightEditorPage>(find.byType(NightEditorPage)).night,
        DateTime.utc(2026, 12, 2),
      );

      router.dispose();
      await sl.reset();
    },
  );

  test(
    'SHF-2 parseNightRouteDate preserves calendar date across timezones',
    () {
      expect(parseNightRouteDate('2026-12-02'), DateTime.utc(2026, 12, 2));
      expect(
        parseNightRouteDate('2026-12-02T00:00:00Z'),
        DateTime.utc(2026, 12, 2),
      );
      expect(
        parseNightRouteDate(null, DateTime(2026, 12, 2, 1, 30)),
        DateTime.utc(2026, 12, 2),
      );
    },
  );
}
