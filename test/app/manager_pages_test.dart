import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/app/injection.dart';
import 'package:rond/app/router.dart';
import 'package:rond/core/clock/clock.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/core/theme/app_theme.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/announcements/domain/usecases/post_announcement.dart';
import 'package:rond/features/announcements/domain/usecases/update_announcement.dart';
import 'package:rond/features/announcements/presentation/blocs/announcement_form_bloc.dart';
import 'package:rond/features/announcements/presentation/pages/new_announcement_page.dart';
import 'package:rond/features/auth/domain/entities/current_user.dart';
import 'package:rond/features/auth/domain/entities/permissions.dart';
import 'package:rond/features/auth/presentation/blocs/auth_bloc.dart';
import 'package:rond/features/auth/presentation/blocs/auth_event.dart';
import 'package:rond/features/auth/presentation/blocs/auth_state.dart';
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/members/domain/entities/member_item.dart';
import 'package:rond/features/members/domain/entities/membership.dart';
import 'package:rond/features/members/domain/entities/user_admin_item.dart';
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
import 'package:rond/features/members/presentation/pages/add_member_page.dart';
import 'package:rond/features/members/presentation/pages/add_user_page.dart';
import 'package:rond/features/members/presentation/pages/admin_users_page.dart';
import 'package:rond/features/members/presentation/pages/members_page.dart';
import 'package:rond/features/places/domain/entities/manage_place_summary.dart';
import 'package:rond/features/places/domain/entities/place.dart';
import 'package:rond/features/places/domain/entities/place_admin_item.dart';
import 'package:rond/features/places/domain/entities/place_duty.dart';
import 'package:rond/features/places/domain/entities/slot.dart';
import 'package:rond/features/places/domain/usecases/create_place.dart';
import 'package:rond/features/places/domain/usecases/delete_place.dart';
import 'package:rond/features/places/domain/usecases/delete_slot.dart';
import 'package:rond/features/places/domain/usecases/reorder_slots.dart';
import 'package:rond/features/places/domain/usecases/save_slot.dart';
import 'package:rond/features/places/domain/usecases/update_place.dart';
import 'package:rond/features/places/domain/usecases/watch_manage_place_summary.dart';
import 'package:rond/features/places/domain/usecases/watch_place.dart';
import 'package:rond/features/places/domain/usecases/watch_place_admin_items.dart';
import 'package:rond/features/places/domain/usecases/watch_place_duties.dart';
import 'package:rond/features/places/domain/usecases/watch_place_slots.dart';
import 'package:rond/features/places/presentation/blocs/admin_places_bloc.dart';
import 'package:rond/features/places/presentation/blocs/manage_place_bloc.dart';
import 'package:rond/features/places/presentation/blocs/place_form_bloc.dart';
import 'package:rond/features/places/presentation/blocs/places_bloc.dart';
import 'package:rond/features/places/presentation/pages/add_place_page.dart';
import 'package:rond/features/places/presentation/pages/admin_places_page.dart';
import 'package:rond/features/places/presentation/pages/manage_place_page.dart';
import 'package:rond/features/places/domain/entities/guard_home_data.dart';
import 'package:rond/features/places/domain/usecases/watch_guard_home.dart';
import 'package:rond/features/schedule/domain/entities/affected_guard.dart';
import 'package:rond/features/schedule/domain/entities/night_view.dart';
import 'package:rond/features/schedule/domain/entities/rotation_preview.dart';
import 'package:rond/features/schedule/domain/entities/schedule_data.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:rond/features/schedule/domain/entities/time_range.dart';
import 'package:rond/features/schedule/domain/usecases/save_rotation_lineup.dart';
import 'package:rond/features/schedule/domain/usecases/watch_guard_picker.dart';
import 'package:rond/features/schedule/domain/usecases/watch_schedule_data.dart';
import 'package:rond/features/schedule/presentation/blocs/add_guard_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/edit_shift_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/edit_shift_event.dart';
import 'package:rond/features/schedule/presentation/blocs/edit_shift_state.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_preview_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_preview_event.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_preview_state.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_setup_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/schedule_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/schedule_event.dart';
import 'package:rond/features/schedule/presentation/blocs/schedule_state.dart';
import 'package:rond/features/schedule/presentation/pages/add_guard_page.dart';
import 'package:rond/features/schedule/presentation/pages/affected_guards_page.dart';
import 'package:rond/features/schedule/presentation/pages/edit_shift_page.dart';
import 'package:rond/features/schedule/presentation/pages/rotation_preview_page.dart';
import 'package:rond/features/schedule/presentation/pages/rotation_setup_page.dart';
import 'package:rond/features/schedule/presentation/pages/schedule_page.dart';
import 'package:rond/features/settings/domain/usecases/set_time_zone.dart';
import 'package:rond/features/settings/domain/usecases/watch_time_zone.dart';
import 'package:rond/features/settings/presentation/blocs/manage_dashboard_bloc.dart';
import 'package:rond/features/settings/presentation/blocs/time_zone_bloc.dart';
import 'package:rond/features/settings/presentation/pages/manage_page.dart';
import 'package:rond/features/settings/presentation/pages/time_zone_page.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_bloc.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_event.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_state.dart';
import 'package:timezone/data/latest.dart' as tzdata;

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockSyncBloc extends MockBloc<SyncStatusEvent, SyncStatus>
    implements SyncStatusBloc {}

class _MockScheduleBloc extends MockBloc<ScheduleEvent, ScheduleState>
    implements ScheduleBloc {}

class _MockEditShiftBloc extends MockBloc<EditShiftEvent, EditShiftState>
    implements EditShiftBloc {}

class _MockPreviewBloc
    extends MockBloc<RotationPreviewEvent, RotationPreviewState>
    implements RotationPreviewBloc {}

class _MockWatchPlace extends Mock implements WatchPlace {}

class _MockWatchPlaceSlots extends Mock implements WatchPlaceSlots {}

class _MockWatchMembers extends Mock implements WatchMembers {}

class _MockWatchAddableUsers extends Mock implements WatchAddableUsers {}

class _MockWatchGuardPicker extends Mock implements WatchGuardPicker {}

class _MockWatchPlaceAdminItems extends Mock implements WatchPlaceAdminItems {}

class _MockWatchUserAdminItems extends Mock implements WatchUserAdminItems {}

class _MockWatchManagePlaceSummary extends Mock
    implements WatchManagePlaceSummary {}

class _MockWatchTimeZone extends Mock implements WatchTimeZone {}

class _MockWatchPlaceDuties extends Mock implements WatchPlaceDuties {}

class _MockWatchGuardHome extends Mock implements WatchGuardHome {}

class _MockCreatePlace extends Mock implements CreatePlace {}

class _MockUpdatePlace extends Mock implements UpdatePlace {}

class _MockDeletePlace extends Mock implements DeletePlace {}

class _MockCreateUser extends Mock implements CreateUser {}

class _MockUpdateUser extends Mock implements UpdateUser {}

class _MockSetUserActive extends Mock implements SetUserActive {}

class _MockResetPassword extends Mock implements ResetPassword {}

class _MockSetTimeZone extends Mock implements SetTimeZone {}

class _MockPostAnnouncement extends Mock implements PostAnnouncement {}

class _MockUpdateAnnouncement extends Mock implements UpdateAnnouncement {}

class _MockWatchScheduleData extends Mock implements WatchScheduleData {}

class _MockReorderSlots extends Mock implements ReorderSlots {}

class _MockSaveSlot extends Mock implements SaveSlot {}

class _MockDeleteSlot extends Mock implements DeleteSlot {}

class _MockSaveRotationLineup extends Mock implements SaveRotationLineup {}

class _MockUpdateMembership extends Mock implements UpdateMembership {}

class _MockMoveMember extends Mock implements MoveMember {}

class _MockRemoveMember extends Mock implements RemoveMember {}

class _MockCountUpcomingShifts extends Mock implements CountUpcomingShifts {}

class _MockAddMembers extends Mock implements AddMembers {}

void main() {
  setUpAll(() {
    tzdata.initializeTimeZones();
    registerFallbackValue(Duration.zero);
    registerFallbackValue(
      const Membership(
        id: 'm',
        placeId: 'p',
        userId: 'u',
        isCoordinator: false,
        isGuard: true,
      ),
    );
  });

  late _MockAuthBloc authBloc;
  late _MockSyncBloc syncBloc;
  late TimezoneCommunityTime time;
  const admin = CurrentUser(
    id: 'ga',
    name: 'GA',
    phone: '0911',
    isGeneralAdmin: true,
    coordinatorPlaceIds: {},
  );
  final place = Place(
    id: 'p1',
    name: 'Market',
    guardsPerSlot: 1,
    rotationAnchorDate: DateTime.utc(2026, 11, 1),
  );
  const user = AppUser(
    id: 'u1',
    firstName: 'daniel',
    lastName: 'tesfaye',
    name: 'daniel tesfaye',
    phone: '0911',
    isGeneralAdmin: false,
    hasSmartphone: true,
    isActive: true,
  );
  const inactiveUser = AppUser(
    id: 'u2',
    firstName: 'mulugeta',
    lastName: 'abebe',
    name: 'mulugeta abebe',
    phone: '0922',
    isGeneralAdmin: false,
    hasSmartphone: false,
    isActive: false,
  );
  const slot = Slot(
    id: 'sl0',
    placeId: 'p1',
    position: 0,
    startTime: Duration(hours: 5),
    startDayOffset: 1,
    durationMinutes: 120,
  );

  setUp(() async {
    await sl.reset();
    authBloc = _MockAuthBloc();
    syncBloc = _MockSyncBloc();
    time = TimezoneCommunityTime('Africa/Nairobi');

    when(() => authBloc.state).thenReturn(const Authenticated(admin));
    when(() => syncBloc.state).thenReturn(const SyncStatus(isOnline: true));
    sl.registerSingleton<Permissions>(const Permissions());
  });

  tearDown(() => sl.reset());

  Widget wrap(Widget child) => MultiBlocProvider(
    providers: [
      BlocProvider<AuthBloc>.value(value: authBloc),
      BlocProvider<SyncStatusBloc>.value(value: syncBloc),
    ],
    child: RepositoryProvider<CommunityTime>.value(
      value: time,
      child: MaterialApp(key: UniqueKey(), theme: buildAppTheme(), home: child),
    ),
  );

  Future<void> pumpPushed(WidgetTester tester, Widget child) async {
    final router = GoRouter(
      initialLocation: '/root',
      routes: [
        GoRoute(
          path: '/root',
          builder: (ctx, _) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => ctx.push('/child'),
                child: const Text('Go'),
              ),
            ),
          ),
        ),
        GoRoute(path: '/child', builder: (_, _) => child),
        GoRoute(
          path: '/manage/place/:placeId',
          builder: (_, s) =>
              ManagePlacePage(placeId: s.pathParameters['placeId']!),
        ),
        GoRoute(
          path: '/affected',
          builder: (_, s) => AffectedGuardsPage(
            rows: (s.extra as List<AffectedRow>?) ?? const [],
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<SyncStatusBloc>.value(value: syncBloc),
        ],
        child: RepositoryProvider<CommunityTime>.value(
          value: time,
          child: MaterialApp.router(
            key: UniqueKey(),
            theme: buildAppTheme(),
            routerConfig: router,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle();
  }

  testWidgets('ManagePage & General Admin screens render all menus and forms', (
    tester,
  ) async {
    final watchPlaceAdmin = _MockWatchPlaceAdminItems();
    final watchUserAdmin = _MockWatchUserAdminItems();
    final watchSummary = _MockWatchManagePlaceSummary();
    final watchTz = _MockWatchTimeZone();
    final watchPlace = _MockWatchPlace();
    final createPlace = _MockCreatePlace();
    final updatePlace = _MockUpdatePlace();
    final deletePlace = _MockDeletePlace();
    final createUser = _MockCreateUser();
    final updateUser = _MockUpdateUser();
    final setUserActive = _MockSetUserActive();
    final setTz = _MockSetTimeZone();
    final postNews = _MockPostAnnouncement();
    final updateNews = _MockUpdateAnnouncement();
    final resetPw = _MockResetPassword();

    when(() => watchPlaceAdmin()).thenAnswer(
      (_) => Stream.value([
        PlaceAdminItem(place, 1, const [user]),
      ]),
    );
    when(() => watchSummary('p1')).thenAnswer(
      (_) => Stream.value(
        ManagePlaceSummary(
          place: place,
          slots: const [slot],
          guardCount: 1,
          coordinators: const ['Daniel Tesfaye'],
          generatedAny: false,
          uncoveredCount: 0,
        ),
      ),
    );
    when(() => watchUserAdmin()).thenAnswer(
      (_) => Stream.value(const [
        UserAdminItem(user, 2),
        UserAdminItem(inactiveUser, 1),
      ]),
    );
    when(() => watchTz()).thenAnswer((_) => Stream.value('Africa/Nairobi'));
    when(() => watchPlace('p1')).thenAnswer((_) => Stream.value(place));
    when(
      () => createPlace(
        name: any(named: 'name'),
        guardsPerSlot: any(named: 'guardsPerSlot'),
        firstSlotStart: any(named: 'firstSlotStart'),
        firstSlotDayOffset: any(named: 'firstSlotDayOffset'),
        firstSlotMinutes: any(named: 'firstSlotMinutes'),
        anchorDate: any(named: 'anchorDate'),
      ),
    ).thenAnswer((_) async => const Ok<String>('p1'));
    when(
      () => updatePlace(
        id: any(named: 'id'),
        name: any(named: 'name'),
      ),
    ).thenAnswer((_) async => const Ok<void>(null));
    when(
      () => createUser(
        firstName: any(named: 'firstName'),
        lastName: any(named: 'lastName'),
        phone: any(named: 'phone'),
        hasSmartphone: any(named: 'hasSmartphone'),
        password: any(named: 'password'),
        isGeneralAdmin: any(named: 'isGeneralAdmin'),
      ),
    ).thenAnswer((_) async => const Ok<String>('hana3344'));
    when(
      () => setUserActive(
        userId: any(named: 'userId'),
        active: any(named: 'active'),
      ),
    ).thenAnswer((_) async => const Ok<void>(null));
    when(
      () => updateUser(
        userId: any(named: 'userId'),
        firstName: any(named: 'firstName'),
        lastName: any(named: 'lastName'),
        phone: any(named: 'phone'),
        hasSmartphone: any(named: 'hasSmartphone'),
        isGeneralAdmin: any(named: 'isGeneralAdmin'),
        isActive: any(named: 'isActive'),
      ),
    ).thenAnswer((_) async => const Ok<void>(null));
    when(() => setTz(any())).thenAnswer((_) async => const Ok<void>(null));
    when(
      () => postNews(
        placeId: any(named: 'placeId'),
        title: any(named: 'title'),
        body: any(named: 'body'),
      ),
    ).thenAnswer((_) async => const Ok<void>(null));
    when(
      () => resetPw(
        userId: any(named: 'userId'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => const Ok<void>(null));

    final nights = NightViewBuilder(const CoverageChecker(), time);
    const clock = SystemClock();

    sl
      ..registerFactory<ManageDashboardBloc>(
        () => ManageDashboardBloc(watchPlaceAdmin),
      )
      ..registerFactory<ManagePlaceBloc>(
        () => ManagePlaceBloc(watchSummary, updatePlace, deletePlace),
      )
      ..registerFactory<AdminPlacesBloc>(
        () => AdminPlacesBloc(watchPlaceAdmin, updatePlace, deletePlace),
      )
      ..registerFactory<PlaceFormBloc>(
        () => PlaceFormBloc(createPlace, nights, clock),
      )
      ..registerFactory<AdminUsersBloc>(
        () => AdminUsersBloc(watchUserAdmin, resetPw, setUserActive),
      )
      ..registerFactory<UserFormBloc>(
        () => UserFormBloc(createUser, updateUser),
      )
      ..registerFactory<TimeZoneBloc>(() => TimeZoneBloc(watchTz, setTz))
      ..registerFactory<AnnouncementFormBloc>(
        () => AnnouncementFormBloc(watchPlace, postNews, updateNews),
      );

    await tester.pumpWidget(wrap(const ManagePage()));
    await tester.pumpAndSettle();
    expect(find.text('Market'), findsOneWidget);
    expect(find.text('Rotation setup'), findsNothing);
    expect(find.text('General admin'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(wrap(const ManagePlacePage(placeId: 'p1')));
    await tester.pumpAndSettle();
    expect(find.text('Market'), findsOneWidget);
    expect(find.text('Schedule & shifts'), findsOneWidget);
    expect(find.text('Members & guards'), findsOneWidget);
    expect(find.text('Slots & rotation'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Post announcement'), 200);
    expect(find.text('Post announcement'), findsOneWidget);

    await tester.pumpWidget(wrap(const AdminPlacesPage()));
    await tester.pumpAndSettle();
    expect(find.text('Market'), findsOneWidget);

    await pumpPushed(tester, const AdminUsersPage());
    expect(find.text('Daniel Tesfaye'), findsOneWidget);
    expect(find.text('Mulugeta Abebe'), findsOneWidget);
    expect(find.text('Unavailable'), findsOneWidget);
    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset password'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'newpw123');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    verify(() => resetPw(userId: 'u1', password: 'newpw123')).called(1);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark unavailable'));
    await tester.pumpAndSettle();
    verify(() => setUserActive(userId: 'u1', active: false)).called(1);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Unavailable (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Daniel Tesfaye'), findsNothing);
    expect(find.text('Mulugeta Abebe'), findsOneWidget);
    await tester.tap(find.text('All (2)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daniel Tesfaye'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    verify(
      () => updateUser(
        userId: 'u1',
        firstName: 'Daniel',
        lastName: 'Tesfaye',
        phone: '0911',
        hasSmartphone: true,
        isGeneralAdmin: false,
        isActive: true,
      ),
    ).called(1);

    await pumpPushed(tester, const AddPlacePage());
    expect(find.text('Guards per slot'), findsNothing);
    await tester.enterText(find.byType(TextField).at(0), 'South Gate');
    await tester.tap(find.text('Save place'));
    await tester.pumpAndSettle();
    verify(
      () => createPlace(
        name: 'South Gate',
        guardsPerSlot: 1,
        firstSlotStart: const Duration(hours: 18),
        firstSlotDayOffset: 0,
        firstSlotMinutes: 180,
        anchorDate: any(named: 'anchorDate'),
      ),
    ).called(1);

    await pumpPushed(tester, const AddUserPage());
    await tester.enterText(find.byType(TextField).at(0), 'Hana');
    await tester.enterText(find.byType(TextField).at(1), 'Tesfaye');
    await tester.enterText(find.byType(TextField).at(2), '0911223344');
    await tester.pumpAndSettle();
    expect(find.textContaining('hana3344'), findsAtLeastNWidgets(1));
    await tester.tap(find.text('Create user'));
    await tester.pumpAndSettle();
    verify(
      () => createUser(
        firstName: 'Hana',
        lastName: 'Tesfaye',
        phone: '0911223344',
        hasSmartphone: true,
        password: 'hana3344',
        isGeneralAdmin: false,
      ),
    ).called(1);
    expect(find.textContaining('hana3344'), findsAtLeastNWidgets(1));
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    await pumpPushed(tester, const TimeZonePage());
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    verify(() => setTz('Africa/Nairobi')).called(1);

    await pumpPushed(tester, const NewAnnouncementPage(placeId: 'p1'));
    await tester.enterText(find.byType(TextField).at(0), 'Alert');
    await tester.enterText(find.byType(TextField).at(1), 'Check gate');
    await tester.tap(find.text('Post'));
    await tester.pumpAndSettle();
    verify(
      () => postNews(placeId: 'p1', title: 'Alert', body: 'Check gate'),
    ).called(1);
  });

  testWidgets(
    'Coordinator screens (Schedule, EditShift readOnly, RotationSetup, Preview, Members, AddGuard, Affected) render cleanly',
    (tester) async {
      final schedBloc = _MockScheduleBloc();
      final editBloc = _MockEditShiftBloc();
      final previewBloc = _MockPreviewBloc();
      final watchPlace = _MockWatchPlace();
      final watchSlots = _MockWatchPlaceSlots();
      final watchMembers = _MockWatchMembers();
      final watchAddable = _MockWatchAddableUsers();
      final watchPicker = _MockWatchGuardPicker();
      final watchSched = _MockWatchScheduleData();
      final saveSlot = _MockSaveSlot();
      final deleteSlot = _MockDeleteSlot();
      final reorderSlots = _MockReorderSlots();
      final saveLineup = _MockSaveRotationLineup();
      final updateMem = _MockUpdateMembership();
      final moveMember = _MockMoveMember();
      final removeMember = _MockRemoveMember();
      final countShifts = _MockCountUpcomingShifts();
      final addMembers = _MockAddMembers();
      final watchSummary = _MockWatchManagePlaceSummary();
      final updatePlace = _MockUpdatePlace();
      final deletePlace = _MockDeletePlace();

      final night = DateTime.utc(2026, 11, 25);
      final start = DateTime.utc(2026, 11, 26, 2);
      final end = DateTime.utc(2026, 11, 26, 4);
      final shift = Shift(
        id: 'sh1',
        placeId: 'p1',
        start: start,
        end: end,
        source: ShiftSource.manual,
        guardIds: const ['u1'],
      );

      when(() => schedBloc.state).thenReturn(
        ScheduleState(
          night: night,
          loading: false,
          place: place,
          hasSlots: true,
          view: NightView(
            night: night,
            shifts: [
              ShiftView(shift, const [user]),
            ],
            uncovered: [TimeRange(start, end)],
          ),
          upcomingUncovered: [
            UncoveredNotice(
              night: DateTime.utc(2026, 11, 28),
              range: TimeRange(start, end),
              shiftId: 'sh1',
            ),
          ],
        ),
      );

      when(() => editBloc.state).thenReturn(
        EditShiftState(
          loading: false,
          data: EditShiftData(shift, [shift], const [user], const {
            'p1': 'Market',
          }, const []),
          start: start,
          end: end,
          guardIds: const ['u1'],
          readOnly: true,
        ),
      );

      when(() => previewBloc.state).thenReturn(
        RotationPreviewState(
          loading: false,
          preview: RotationPreview(
            placeName: 'Market',
            nights: [
              RotationPreviewNight(night, [
                RotationPreviewLine(
                  start: start,
                  end: end,
                  guardNames: const ['Daniel'],
                  changed: true,
                ),
              ]),
            ],
            shifts: [
              GeneratedShift(
                slotId: 'sl0',
                nightDate: night,
                start: start,
                end: end,
                guardIds: const ['u1'],
              ),
            ],
            beforeShifts: const [],
            usersById: const {'u1': user},
            from: start,
            to: end,
            changedCount: 1,
            uncoveredCount: 0,
          ),
        ),
      );

      when(() => watchPlace('p1')).thenAnswer((_) => Stream.value(place));
      when(
        () => watchSlots('p1'),
      ).thenAnswer((_) => Stream.value(const [slot]));
      when(() => watchMembers('p1')).thenAnswer(
        (_) => Stream.value(
          const MembersData(
            [
              MemberItem(
                Membership(
                  id: 'm1',
                  placeId: 'p1',
                  userId: 'u1',
                  isCoordinator: false,
                  isGuard: true,
                  rotationOrder: 0,
                ),
                user,
                null,
              ),
            ],
            [slot],
          ),
        ),
      );
      when(() => watchSched('p1')).thenAnswer(
        (_) => Stream.value(
          ScheduleData(place, const [slot], const [], const [user]),
        ),
      );
      when(
        () => watchAddable('p1'),
      ).thenAnswer((_) => Stream.value(const [user]));
      when(
        () => watchPicker('p1'),
      ).thenAnswer((_) => Stream.value(const GuardPickerData([user], [])));
      when(
        () => saveSlot(
          placeId: 'p1',
          existing: any(named: 'existing'),
          startTime: any(named: 'startTime'),
          startDayOffset: any(named: 'startDayOffset'),
          durationMinutes: any(named: 'durationMinutes'),
        ),
      ).thenAnswer((_) async => const Ok<void>(null));
      when(
        () => updateMem(any()),
      ).thenAnswer((_) async => const Ok<void>(null));
      when(
        () => reorderSlots('p1', const ['sl_early', 'sl_late']),
      ).thenAnswer((_) async => const Ok<void>(null));
      when(() => watchSummary('p1')).thenAnswer(
        (_) => Stream.value(
          ManagePlaceSummary(
            place: place,
            slots: const [slot],
            guardCount: 1,
            coordinators: const [],
            generatedAny: false,
            uncoveredCount: 0,
          ),
        ),
      );
      when(
        () => updatePlace(id: 'p1', name: 'Central'),
      ).thenAnswer((_) async => const Ok<void>(null));

      final nights = NightViewBuilder(const CoverageChecker(), time);
      const clock = SystemClock();

      sl
        ..registerFactory<ScheduleBloc>(() => schedBloc)
        ..registerFactory<EditShiftBloc>(() => editBloc)
        ..registerFactory<RotationPreviewBloc>(() => previewBloc)
        ..registerFactory<RotationSetupBloc>(
          () => RotationSetupBloc(
            watchPlace,
            watchSlots,
            watchMembers,
            watchSched,
            saveSlot,
            deleteSlot,
            reorderSlots,
            saveLineup,
            nights,
            clock,
          ),
        )
        ..registerFactory<MembersBloc>(
          () => MembersBloc(
            watchMembers,
            moveMember,
            updateMem,
            removeMember,
            countShifts,
          ),
        )
        ..registerFactory<AddMemberBloc>(
          () => AddMemberBloc(watchAddable, addMembers),
        )
        ..registerFactory<AddGuardBloc>(() => AddGuardBloc(watchPicker))
        ..registerFactory<ManagePlaceBloc>(
          () => ManagePlaceBloc(watchSummary, updatePlace, deletePlace),
        );

      await tester.pumpWidget(wrap(const SchedulePage(placeId: 'p1')));
      await tester.pumpAndSettle();
      expect(find.text('Market schedule'), findsOneWidget);
      expect(find.text('1 uncovered period in next 30 days'), findsOneWidget);

      await tester.pumpWidget(
        wrap(const EditShiftPage(placeId: 'p1', shiftId: 'sh1')),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('This shift has already ended and is read-only.'),
        findsOneWidget,
      );
      expect(find.text('Save'), findsNothing);

      await tester.pumpWidget(wrap(const RotationSetupPage(placeId: 'p1')));
      await tester.pumpAndSettle();
      expect(find.text('Market rotation'), findsOneWidget);
      expect(find.text('Guards per slot'), findsNothing);
      await tester.scrollUntilVisible(find.text('Add slot'), 200);
      await tester.tap(find.text('Add slot'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      verify(
        () => saveSlot(
          placeId: 'p1',
          existing: null,
          startTime: const Duration(hours: 18),
          startDayOffset: 0,
          durationMinutes: 180,
        ),
      ).called(1);

      await tester.scrollUntilVisible(find.text("2. Today's shifts"), 200);
      expect(find.text("2. Today's shifts"), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Assign'), 200);
      await tester.tap(find.text('Assign'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Daniel Tesfaye').last);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('How rotation works'), 200);
      expect(find.text('How rotation works'), findsOneWidget);

      await tester.pumpWidget(wrap(const RotationPreviewPage(placeId: 'p1')));
      await tester.pumpAndSettle();
      expect(find.text('Preview rotation'), findsOneWidget);
      expect(find.text('Changed'), findsOneWidget);

      await tester.pumpWidget(wrap(const MembersPage(placeId: 'p1')));
      await tester.pumpAndSettle();
      expect(find.text('Rotation 1'), findsOneWidget);

      await tester.pumpWidget(wrap(const AddMemberPage(placeId: 'p1')));
      await tester.pumpAndSettle();
      expect(find.text('Add member'), findsOneWidget);

      await tester.pumpWidget(wrap(const AddGuardPage(placeId: 'p1')));
      await tester.pumpAndSettle();
      expect(find.text('This place'), findsOneWidget);

      await tester.pumpWidget(
        wrap(
          const AffectedGuardsPage(
            rows: [
              AffectedRow(
                name: 'Daniel',
                phone: '0911',
                description: 'Added to Market',
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Tell these guards'), findsOneWidget);
      expect(find.byTooltip('Call Daniel'), findsOneWidget);

      when(() => watchSlots('p1')).thenAnswer(
        (_) => Stream.value(const [
          Slot(
            id: 'sl_late',
            placeId: 'p1',
            position: 0,
            startTime: Duration(hours: 22),
            startDayOffset: 0,
            durationMinutes: 120,
          ),
          Slot(
            id: 'sl_early',
            placeId: 'p1',
            position: 1,
            startTime: Duration(hours: 18),
            startDayOffset: 0,
            durationMinutes: 180,
          ),
        ]),
      );
      await tester.pumpWidget(wrap(const RotationSetupPage(placeId: 'p1')));
      await tester.pumpAndSettle();
      expect(find.text('Sort by time'), findsOneWidget);
      await tester.tap(find.text('Sort by time'));
      await tester.pumpAndSettle();
      verify(() => reorderSlots('p1', const ['sl_early', 'sl_late'])).called(1);

      when(() => editBloc.state).thenReturn(
        EditShiftState(
          loading: false,
          data: EditShiftData(shift, [shift], const [user], const {
            'p1': 'Market',
          }, const []),
          start: start,
          end: end,
          guardIds: const ['u1'],
          readOnly: false,
        ),
      );
      await tester.pumpWidget(
        wrap(const EditShiftPage(placeId: 'p1', shiftId: 'sh1')),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Delete edited shift'), 200);
      await tester.tap(find.text('Delete edited shift'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      verify(() => editBloc.add(const EditShiftDeleted())).called(1);

      await tester.pumpWidget(wrap(const ManagePlacePage(placeId: 'p1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Central');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      verify(() => updatePlace(id: 'p1', name: 'Central')).called(1);
    },
  );

  testWidgets(
    'GA defaults to /manage dashboard on startup instead of /places',
    (tester) async {
      final watchPlaceAdmin = _MockWatchPlaceAdminItems();
      final watchDuties = _MockWatchPlaceDuties();
      final watchGuardHome = _MockWatchGuardHome();
      when(() => watchPlaceAdmin()).thenAnswer(
        (_) => Stream.value([
          PlaceAdminItem(place, 1, const [user]),
        ]),
      );
      when(
        () => watchDuties(),
      ).thenAnswer((_) => Stream.value(const <PlaceDuty>[]));
      when(() => watchGuardHome()).thenAnswer(
        (_) => Stream.value(
          const GuardHomeData(
            todayShift: null,
            todayCompanions: [],
            otherPlacesSameShiftToday: [],
            upcomingShifts: [],
          ),
        ),
      );

      sl
        ..registerFactory<ManageDashboardBloc>(
          () => ManageDashboardBloc(watchPlaceAdmin),
        )
        ..registerFactory<PlacesBloc>(
          () => PlacesBloc(watchDuties, watchGuardHome),
        );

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
      await tester.pumpAndSettle();

      expect(find.byType(ManagePage), findsOneWidget);
      expect(find.text('Market'), findsOneWidget);
      router.dispose();
    },
  );
}
