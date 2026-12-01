import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/app/injection.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/core/theme/app_theme.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/alarms/domain/entities/account_data.dart';
import 'package:rond/features/alarms/domain/entities/alarm_permission_status.dart';
import 'package:rond/features/alarms/domain/entities/alarm_settings_data.dart';
import 'package:rond/features/alarms/domain/entities/my_shift.dart';
import 'package:rond/features/alarms/presentation/blocs/alarm_guide_bloc.dart';
import 'package:rond/features/alarms/presentation/blocs/alarm_guide_event.dart';
import 'package:rond/features/alarms/presentation/blocs/alarm_guide_state.dart';
import 'package:rond/features/alarms/presentation/blocs/my_shifts_bloc.dart';
import 'package:rond/features/alarms/presentation/blocs/my_shifts_event.dart';
import 'package:rond/features/alarms/presentation/blocs/my_shifts_state.dart';
import 'package:rond/features/alarms/presentation/pages/alarm_guide_page.dart';
import 'package:rond/features/alarms/presentation/pages/my_shifts_page.dart';
import 'package:rond/features/announcements/domain/entities/announcement.dart';
import 'package:rond/features/announcements/domain/entities/feed_item.dart';
import 'package:rond/features/announcements/presentation/blocs/announcement_form_bloc.dart';
import 'package:rond/features/announcements/presentation/blocs/announcement_form_event.dart';
import 'package:rond/features/announcements/presentation/blocs/announcement_form_state.dart';
import 'package:rond/features/announcements/presentation/blocs/news_bloc.dart';
import 'package:rond/features/announcements/presentation/blocs/news_event.dart';
import 'package:rond/features/announcements/presentation/blocs/news_state.dart';
import 'package:rond/features/announcements/presentation/pages/new_announcement_page.dart';
import 'package:rond/features/announcements/presentation/pages/news_page.dart';
import 'package:rond/features/auth/domain/entities/current_user.dart';
import 'package:rond/features/auth/domain/entities/permissions.dart';
import 'package:rond/features/auth/presentation/blocs/account_bloc.dart';
import 'package:rond/features/auth/presentation/blocs/account_event.dart';
import 'package:rond/features/auth/presentation/blocs/account_state.dart';
import 'package:rond/features/auth/presentation/blocs/auth_bloc.dart';
import 'package:rond/features/auth/presentation/blocs/auth_event.dart';
import 'package:rond/features/auth/presentation/blocs/auth_state.dart';
import 'package:rond/features/auth/presentation/pages/account_page.dart';
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/members/domain/entities/member_item.dart';
import 'package:rond/features/members/domain/entities/membership.dart';
import 'package:rond/features/members/domain/entities/user_admin_item.dart';
import 'package:rond/features/members/presentation/blocs/admin_users_bloc.dart';
import 'package:rond/features/members/presentation/blocs/admin_users_event.dart';
import 'package:rond/features/members/presentation/blocs/admin_users_state.dart';
import 'package:rond/features/members/presentation/pages/admin_users_page.dart';
import 'package:rond/features/places/domain/entities/guard_home_data.dart';
import 'package:rond/features/places/domain/entities/manage_place_summary.dart';
import 'package:rond/features/places/domain/entities/place.dart';
import 'package:rond/features/places/domain/entities/place_admin_item.dart';
import 'package:rond/features/places/domain/entities/place_detail_data.dart';
import 'package:rond/features/places/domain/entities/place_duty.dart';
import 'package:rond/features/places/domain/entities/slot.dart';
import 'package:rond/features/places/presentation/blocs/admin_places_bloc.dart';
import 'package:rond/features/places/presentation/blocs/admin_places_event.dart';
import 'package:rond/features/places/presentation/blocs/admin_places_state.dart';
import 'package:rond/features/places/presentation/blocs/manage_place_bloc.dart';
import 'package:rond/features/places/presentation/blocs/manage_place_event.dart';
import 'package:rond/features/places/presentation/blocs/manage_place_state.dart';
import 'package:rond/features/places/presentation/blocs/place_detail_bloc.dart';
import 'package:rond/features/places/presentation/blocs/place_detail_event.dart';
import 'package:rond/features/places/presentation/blocs/place_detail_state.dart';
import 'package:rond/features/places/presentation/blocs/place_form_bloc.dart';
import 'package:rond/features/places/presentation/blocs/place_form_event.dart';
import 'package:rond/features/places/presentation/blocs/place_form_state.dart';
import 'package:rond/features/places/presentation/blocs/places_bloc.dart';
import 'package:rond/features/places/presentation/blocs/places_event.dart';
import 'package:rond/features/places/presentation/blocs/places_state.dart';
import 'package:rond/features/places/presentation/pages/add_place_page.dart';
import 'package:rond/features/places/presentation/pages/admin_places_page.dart';
import 'package:rond/features/places/presentation/pages/manage_place_page.dart';
import 'package:rond/features/places/presentation/pages/place_detail_page.dart';
import 'package:rond/features/places/presentation/pages/places_page.dart';
import 'package:rond/features/schedule/domain/entities/night_view.dart';
import 'package:rond/features/schedule/domain/entities/schedule_data.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:rond/features/schedule/domain/entities/time_range.dart';
import 'package:rond/features/schedule/presentation/blocs/edit_shift_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/edit_shift_event.dart';
import 'package:rond/features/schedule/presentation/blocs/edit_shift_state.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_setup_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_setup_event.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_setup_state.dart';
import 'package:rond/features/schedule/presentation/blocs/schedule_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/schedule_event.dart';
import 'package:rond/features/schedule/presentation/blocs/schedule_state.dart';
import 'package:rond/features/schedule/presentation/pages/edit_shift_page.dart';
import 'package:rond/features/schedule/presentation/pages/rotation_setup_page.dart';
import 'package:rond/features/schedule/presentation/pages/schedule_page.dart';
import 'package:rond/features/settings/presentation/blocs/manage_dashboard_bloc.dart';
import 'package:rond/features/settings/presentation/blocs/manage_dashboard_event.dart';
import 'package:rond/features/settings/presentation/blocs/manage_dashboard_state.dart';
import 'package:rond/features/settings/presentation/blocs/time_zone_bloc.dart';
import 'package:rond/features/settings/presentation/blocs/time_zone_event.dart';
import 'package:rond/features/settings/presentation/blocs/time_zone_state.dart';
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

class _MockManagePlaceBloc extends MockBloc<ManagePlaceEvent, ManagePlaceState>
    implements ManagePlaceBloc {}

class _MockAdminPlacesBloc extends MockBloc<AdminPlacesEvent, AdminPlacesState>
    implements AdminPlacesBloc {}

class _MockPlaceFormBloc extends MockBloc<PlaceFormEvent, PlaceFormState>
    implements PlaceFormBloc {}

class _MockManageDashBloc
    extends MockBloc<ManageDashboardEvent, ManageDashboardState>
    implements ManageDashboardBloc {}

class _MockPlacesBloc extends MockBloc<PlacesEvent, PlacesState>
    implements PlacesBloc {}

class _MockPlaceDetailBloc extends MockBloc<PlaceDetailEvent, PlaceDetailState>
    implements PlaceDetailBloc {}

class _MockNewsBloc extends MockBloc<NewsEvent, NewsState>
    implements NewsBloc {}

class _MockAnnFormBloc
    extends MockBloc<AnnouncementFormEvent, AnnouncementFormState>
    implements AnnouncementFormBloc {}

class _MockMyShiftsBloc extends MockBloc<MyShiftsEvent, MyShiftsState>
    implements MyShiftsBloc {}

class _MockAccountBloc extends MockBloc<AccountEvent, AccountState>
    implements AccountBloc {}

class _MockAlarmGuideBloc extends MockBloc<AlarmGuideEvent, AlarmGuideState>
    implements AlarmGuideBloc {}

class _MockScheduleBloc extends MockBloc<ScheduleEvent, ScheduleState>
    implements ScheduleBloc {}

class _MockEditShiftBloc extends MockBloc<EditShiftEvent, EditShiftState>
    implements EditShiftBloc {}

class _MockRotationSetupBloc
    extends MockBloc<RotationSetupEvent, RotationSetupState>
    implements RotationSetupBloc {}

class _MockAdminUsersBloc extends MockBloc<AdminUsersEvent, AdminUsersState>
    implements AdminUsersBloc {}

class _MockTimeZoneBloc extends MockBloc<TimeZoneEvent, TimeZoneState>
    implements TimeZoneBloc {}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  const admin = CurrentUser(
    id: 'ga',
    name: 'Admin',
    phone: '0911',
    isGeneralAdmin: true,
    coordinatorPlaceIds: {'p1'},
  );
  const coordOnly = CurrentUser(
    id: 'co',
    name: 'Coord',
    phone: '0922',
    isGeneralAdmin: false,
    coordinatorPlaceIds: {'p1'},
  );
  final place = Place(
    id: 'p1',
    name: 'Market',
    guardsPerSlot: 1,
    rotationAnchorDate: DateTime.utc(2026, 11, 1),
  );
  const s0 = Slot(
    id: 's0',
    placeId: 'p1',
    position: 0,
    startTime: Duration(hours: 18),
    startDayOffset: 0,
    durationMinutes: 180,
  );
  const u1 = AppUser(
    id: 'u1',
    firstName: 'adane',
    lastName: 'kebede',
    name: 'adane kebede',
    phone: '0911000001',
    isGeneralAdmin: false,
    hasSmartphone: true,
    isActive: true,
  );

  late _MockAuthBloc authBloc;
  late _MockSyncBloc syncBloc;
  late TimezoneCommunityTime time;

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

  Future<GoRouter> pushPage(WidgetTester tester, Widget child) async {
    final router = GoRouter(
      initialLocation: '/root',
      routes: [
        GoRoute(
          path: '/root',
          builder: (ctx, _) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => ctx.push('/page'),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
        GoRoute(path: '/page', builder: (_, _) => child),
        GoRoute(
          path: '/places/:id',
          builder: (_, _) => const Scaffold(body: Text('PlaceDetailRoute')),
        ),
        GoRoute(
          path: '/account',
          builder: (_, _) => const Scaffold(body: Text('AccountRoute')),
        ),
        GoRoute(
          path: '/my-shifts',
          builder: (_, _) => const Scaffold(body: Text('MyShiftsRoute')),
        ),
        GoRoute(
          path: '/alarm-guide',
          builder: (_, _) => const Scaffold(body: Text('AlarmGuideRoute')),
        ),
        GoRoute(
          path: '/announcement/edit',
          builder: (_, _) => const Scaffold(body: Text('EditAnnRoute')),
        ),
        GoRoute(
          path: '/manage/users',
          builder: (_, _) => const Scaffold(body: Text('UsersRoute')),
        ),
        GoRoute(
          path: '/manage/time-zone',
          builder: (_, _) => const Scaffold(body: Text('TzRoute')),
        ),
        GoRoute(
          path: '/manage/places/add',
          builder: (_, _) => const Scaffold(body: Text('AddPlaceRoute')),
        ),
        GoRoute(
          path: '/manage/place/:id',
          builder: (_, _) => const Scaffold(body: Text('ManagePlaceRoute')),
        ),
        GoRoute(
          path: '/manage/place/:id/schedule',
          builder: (_, _) => const Scaffold(body: Text('ScheduleRoute')),
        ),
        GoRoute(
          path: '/manage/place/:id/members',
          builder: (_, _) => const Scaffold(body: Text('MembersRoute')),
        ),
        GoRoute(
          path: '/manage/place/:id/members/add',
          builder: (_, _) => const Scaffold(body: Text('AddMemberRoute')),
        ),
        GoRoute(
          path: '/manage/place/:id/rotation',
          builder: (_, _) => const Scaffold(body: Text('RotationRoute')),
        ),
        GoRoute(
          path: '/manage/place/:id/rotation/preview',
          builder: (_, _) => const Scaffold(body: Text('PreviewRoute')),
        ),
        GoRoute(
          path: '/manage/place/:id/announcement',
          builder: (_, _) => const Scaffold(body: Text('PlaceAnnRoute')),
        ),
        GoRoute(
          path: '/manage/place/:id/shift/:sid',
          builder: (_, _) => const Scaffold(body: Text('EditShiftRoute')),
        ),
        GoRoute(
          path: '/manage/place/:id/add-guard',
          builder: (ctx, _) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => ctx.pop('u2'),
                child: const Text('PickGuard2'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/manage/users/add',
          builder: (_, _) => const Scaffold(body: Text('AddUserRoute')),
        ),
        GoRoute(
          path: '/affected',
          builder: (_, _) => const Scaffold(body: Text('AffectedRoute')),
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
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets(
    'ManagePlacePage, AdminPlacesPage, AddPlacePage, and ManagePage cover all navigation and menu callbacks',
    (tester) async {
      final mpb = _MockManagePlaceBloc();
      final apb = _MockAdminPlacesBloc();
      final pfb = _MockPlaceFormBloc();
      final mdb = _MockManageDashBloc();

      final mpbCtrl = StreamController<ManagePlaceState>.broadcast();
      final apbCtrl = StreamController<AdminPlacesState>.broadcast();
      addTearDown(mpbCtrl.close);
      addTearDown(apbCtrl.close);

      // 1. ManagePlacePage: uncovered banner, PlaceActionsMenu delete, and error snackbar
      final mpInit = ManagePlaceState(
        loading: false,
        summary: ManagePlaceSummary(
          place: place,
          slots: const [s0],
          guardCount: 0,
          coordinators: const [],
          generatedAny: true,
          uncoveredCount: 2,
        ),
      );
      whenListen(mpb, mpbCtrl.stream, initialState: mpInit);
      sl
        ..registerFactory<ManagePlaceBloc>(() => mpb)
        ..registerFactory<AdminPlacesBloc>(() => apb)
        ..registerFactory<PlaceFormBloc>(() => pfb)
        ..registerFactory<ManageDashboardBloc>(() => mdb);

      final r1 = await pushPage(tester, const ManagePlacePage(placeId: 'p1'));
      expect(find.text('No coordinator assigned yet'), findsOneWidget);
      await tester.tap(find.text('Add guard'));
      await tester.pumpAndSettle();
      expect(find.text('AddMemberRoute'), findsOneWidget);
      r1.pop();
      await tester.pumpAndSettle();

      // Tap PlaceActionsMenu Delete -> Confirm
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete place'));
      await tester.pumpAndSettle();
      verify(() => mpb.add(const ManagePlaceDeleted('p1'))).called(1);

      mpbCtrl.add(mpInit.copyWith(error: 'Err'));
      await tester.pump();
      mpbCtrl.add(mpInit.copyWith(deleted: true));
      await tester.pumpAndSettle();
      r1.dispose();

      // 2. AdminPlacesPage: error, rename, delete, Add place button, card tap
      final apInit = AdminPlacesState(
        loading: false,
        items: [PlaceAdminItem(place, 1, const [])],
      );
      whenListen(apb, apbCtrl.stream, initialState: apInit);
      final r2 = await pushPage(tester, const AdminPlacesPage());
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'New Name');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      verify(
        () => apb.add(const AdminPlaceRenamed(id: 'p1', name: 'New Name')),
      ).called(1);
      await tester.tap(find.text('Add place'));
      await tester.pumpAndSettle();
      expect(find.text('AddPlaceRoute'), findsOneWidget);
      r2.pop();
      await tester.pumpAndSettle();
      apbCtrl.add(apInit.copyWith(error: 'Place err'));
      await tester.pump();
      r2.dispose();

      // 3. AddPlacePage: time pickers & Starts after midnight checkbox
      when(
        () => pfb.state,
      ).thenReturn(const PlaceFormState(error: 'Place invalid'));
      final r3 = await pushPage(tester, const AddPlacePage());
      await tester.tap(find.textContaining('First slot starts'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('First slot ends'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Starts after midnight'));
      await tester.pumpAndSettle();
      r3.dispose();

      // 4. ManagePage: GA empty + Coordinator view
      when(
        () => mdb.state,
      ).thenReturn(const ManageDashboardState(loading: false, items: []));
      final r4 = await pushPage(tester, const ManagePage());
      expect(find.text('No places yet'), findsOneWidget);
      await tester.tap(find.text('Users'));
      await tester.pumpAndSettle();
      r4.dispose();

      when(() => authBloc.state).thenReturn(const Authenticated(coordOnly));
      final r5 = await pushPage(tester, const ManagePage());
      expect(find.text('Coordinator'), findsOneWidget);
      r5.dispose();
    },
  );

  testWidgets(
    'PlacesPage, PlaceDetailPage, NewsPage, NewAnnouncementPage, MyShiftsPage, AccountPage, and AlarmGuidePage cover remaining lines',
    (tester) async {
      final pb = _MockPlacesBloc();
      final pdb = _MockPlaceDetailBloc();
      final nb = _MockNewsBloc();
      final afb = _MockAnnFormBloc();
      final msb = _MockMyShiftsBloc();
      final acb = _MockAccountBloc();
      final agb = _MockAlarmGuideBloc();

      final shift = Shift(
        id: 'sh1',
        placeId: 'p1',
        nightDate: DateTime.utc(2026, 11, 25),
        start: DateTime.utc(2026, 11, 25, 19),
        end: DateTime.utc(2026, 11, 25, 21),
        source: ShiftSource.generated,
        guardIds: const ['u1'],
      );
      final homeData = GuardHomeData(
        todayShift: MyShift(shift, 'Market', true),
        todayCompanions: const [],
        otherPlacesSameShiftToday: [
          OtherPlaceShiftGroup(
            placeId: 'p1',
            placeName: 'Market',
            shift: shift,
            guards: const [u1],
          ),
        ],
        upcomingShifts: [
          MyShift(shift, 'Market', true, companions: const [u1]),
          MyShift(shift, 'North', false),
        ],
      );

      when(() => pb.state).thenReturn(
        PlacesState(
          loading: false,
          places: [
            PlaceDuty(
              place: place,
              onDuty: const [],
              nextShift: null,
              nextGuards: const [],
            ),
          ],
          guardHome: homeData,
        ),
      );
      when(() => pdb.state).thenReturn(
        const PlaceDetailState(
          loading: false,
          data: PlaceDetailData(duty: null, announcements: []),
        ),
      );

      final newsCtrl = StreamController<NewsState>.broadcast();
      addTearDown(newsCtrl.close);
      final newsLoaded = NewsState(
        loading: false,
        items: [
          FeedItem(
            Announcement(
              id: 'a1',
              placeId: 'p1',
              title: 'Notice',
              body: 'Body',
              createdAt: DateTime.utc(2026, 11, 25),
            ),
            'market',
            true,
          ),
        ],
      );
      whenListen(nb, newsCtrl.stream, initialState: newsLoaded);

      when(() => afb.state).thenReturn(
        const AnnouncementFormState(
          loading: false,
          placeId: 'p1',
          placeName: 'Market',
          allPlaces: false,
        ),
      );
      when(() => msb.state).thenReturn(
        const MyShiftsState(loading: false, settings: null, shifts: []),
      );
      when(() => acb.state).thenReturn(
        const AccountState(
          loading: false,
          data: AccountData(admin, AlarmSettingsData()),
        ),
      );
      when(() => agb.state).thenReturn(
        const AlarmGuideState(
          status: AlarmPermissionStatus(
            exactAlarm: true,
            notifications: true,
            batteryUnrestricted: true,
          ),
        ),
      );

      sl
        ..registerFactory<PlacesBloc>(() => pb)
        ..registerFactory<PlaceDetailBloc>(() => pdb)
        ..registerFactory<NewsBloc>(() => nb)
        ..registerFactory<AnnouncementFormBloc>(() => afb)
        ..registerFactory<MyShiftsBloc>(() => msb)
        ..registerFactory<AccountBloc>(() => acb)
        ..registerFactory<AlarmGuideBloc>(() => agb);

      when(
        () => syncBloc.state,
      ).thenReturn(const SyncStatus(isOnline: true, failure: OfflineFailure()));
      final r1 = await pushPage(tester, const PlacesPage());
      expect(find.text('Watching solo tonight.'), findsOneWidget);
      await tester.tap(find.text('Add place'));
      await tester.pumpAndSettle();
      expect(find.text('AddPlaceRoute'), findsOneWidget);
      r1.dispose();

      final r2 = await pushPage(
        tester,
        const PlaceDetailPage(placeId: 'missing'),
      );
      expect(find.text('Place not found'), findsOneWidget);
      r2.dispose();

      final r3 = await pushPage(tester, const NewsPage());
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      verify(() => nb.add(const NewsDeleteRequested('a1'))).called(1);
      newsCtrl.add(
        const NewsState(loading: false, items: [], error: 'Del err'),
      );
      await tester.pump();
      r3.dispose();

      final r4 = await pushPage(
        tester,
        const NewAnnouncementPage(placeId: 'p1'),
      );
      await tester.tap(find.text('All places'));
      verify(() => afb.add(const AnnouncementTargetChanged(true))).called(1);
      r4.dispose();

      final r5 = await pushPage(tester, const MyShiftsPage());
      await tester.tap(find.text('Set up'));
      await tester.pumpAndSettle();
      r5.dispose();

      final r6 = await pushPage(tester, const AccountPage());
      await tester.ensureVisible(find.text('Log out'));
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log out').last);
      await tester.pumpAndSettle();
      verify(() => authBloc.add(const AuthLogoutRequested())).called(1);
      r6.dispose();

      final r7 = await pushPage(tester, const AlarmGuidePage());
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      verify(
        () => agb.add(const AlarmGuideRefreshed()),
      ).called(greaterThanOrEqualTo(1));
      r7.dispose();
    },
  );

  testWidgets(
    'ManagePlace, Schedule, EditShift, RotationSetup, AdminUsers, and TimeZone cover interactive callbacks',
    (tester) async {
      final mpb = _MockManagePlaceBloc();
      final sb = _MockScheduleBloc();
      final esb = _MockEditShiftBloc();
      final rsb = _MockRotationSetupBloc();
      final aub = _MockAdminUsersBloc();
      final tzb = _MockTimeZoneBloc();

      const u2 = AppUser(
        id: 'u2',
        name: 'Kebede Inactive',
        phone: '0922000002',
        isGeneralAdmin: true,
        hasSmartphone: false,
        isActive: false,
      );
      final night = DateTime.utc(2030, 11, 25);
      final sh = Shift(
        id: 'sh1',
        placeId: 'p1',
        nightDate: night,
        start: DateTime.utc(2030, 11, 25, 19),
        end: DateTime.utc(2030, 11, 25, 22),
        source: ShiftSource.generated,
        guardIds: const ['u1'],
      );
      const s1 = Slot(
        id: 's1',
        placeId: 'p1',
        position: 1,
        startTime: Duration(hours: 21),
        startDayOffset: 0,
        durationMinutes: 180,
      );

      when(() => mpb.state).thenReturn(
        ManagePlaceState(
          loading: false,
          summary: ManagePlaceSummary(
            place: place,
            slots: const [s0, s1],
            guardCount: 1,
            coordinators: const ['Coord'],
            generatedAny: true,
            uncoveredCount: 1,
          ),
        ),
      );
      when(() => sb.state).thenReturn(
        ScheduleState(
          night: night,
          loading: false,
          place: place,
          hasSlots: true,
          view: NightView(
            night: night,
            shifts: [
              ShiftView(sh, const [u1]),
            ],
            uncovered: [
              TimeRange(
                DateTime.utc(2030, 11, 25, 15),
                DateTime.utc(2030, 11, 25, 18),
              ),
            ],
          ),
          upcomingUncovered: [
            UncoveredNotice(
              night: night.add(const Duration(days: 1)),
              range: TimeRange(
                DateTime.utc(2030, 11, 26, 15),
                DateTime.utc(2030, 11, 26, 18),
              ),
              shiftId: 'sh2',
            ),
          ],
          ungeneratedNights: 2,
        ),
      );
      final esCtrl = StreamController<EditShiftState>.broadcast();
      final esInit = EditShiftState(
        shiftId: 'sh1',
        loading: false,
        data: EditShiftData(sh, [sh], const [u1, u2], const {
          'p1': 'Market',
        }, const []),
        start: sh.start,
        end: sh.end,
        guardIds: const [],
        readOnly: false,
      );
      whenListen(esb, esCtrl.stream, initialState: esInit);
      when(() => rsb.state).thenReturn(
        RotationSetupState(
          loading: false,
          placeId: 'p1',
          place: place,
          slots: const [s0, s1],
          activeGuards: const [
            MemberItem(
              Membership(
                id: 'm1',
                placeId: 'p1',
                userId: 'u1',
                isCoordinator: false,
                isGuard: true,
              ),
              u1,
              null,
            ),
          ],
          slotByUser: const {'u1': 's0'},
        ),
      );
      when(() => aub.state).thenReturn(
        AdminUsersState(loading: false, items: const [UserAdminItem(u2, 0)]),
      );
      when(
        () => tzb.state,
      ).thenReturn(const TimeZoneState(loading: false, zone: 'Africa/Nairobi'));

      sl
        ..registerFactory<ManagePlaceBloc>(() => mpb)
        ..registerFactory<ScheduleBloc>(() => sb)
        ..registerFactory<EditShiftBloc>(() => esb)
        ..registerFactory<RotationSetupBloc>(() => rsb)
        ..registerFactory<AdminUsersBloc>(() => aub)
        ..registerFactory<TimeZoneBloc>(() => tzb);

      // 1. ManagePlacePage: View uncovered, Generate next 30 days bottom button, all 4 MenuRows
      final r1 = await pushPage(tester, const ManagePlacePage(placeId: 'p1'));
      for (final label in [
        'View',
        'Schedule & shifts',
        'Members & guards',
        'Slots & rotation',
        'Post announcement',
        'Generate next 30 days',
      ]) {
        await tester.ensureVisible(find.text(label));
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        r1.pop();
        await tester.pumpAndSettle();
      }
      r1.dispose();

      // 2. SchedulePage: date picker, Add guard quick sheet -> Edit times, Edit upcoming, View upcoming offline, Generate next 30 days
      final r2 = await pushPage(tester, const SchedulePage(placeId: 'p1'));
      await tester.tap(find.byIcon(Icons.calendar_today_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add guard'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit times or delete shift'));
      await tester.pumpAndSettle();
      r2.pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      r2.pop();
      await tester.pumpAndSettle();
      when(() => syncBloc.state).thenReturn(const SyncStatus(isOnline: false));
      await tester.pump();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      when(() => syncBloc.state).thenReturn(const SyncStatus(isOnline: true));
      await tester.ensureVisible(find.text('Generate next 30 days'));
      await tester.tap(find.text('Generate next 30 days'));
      await tester.pumpAndSettle();
      r2.pop();
      await tester.pumpAndSettle();
      r2.dispose();

      // 3. EditShiftPage: No guard assigned, pick Start/End time, Add guard result, empty affected pop
      final r3 = await pushPage(
        tester,
        const EditShiftPage(placeId: 'p1', shiftId: 'sh1'),
      );
      expect(find.text('No guard assigned'), findsOneWidget);
      await tester.tap(find.textContaining('Start '));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('End '));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Add guard'));
      await tester.tap(find.text('Add guard'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('PickGuard2'));
      await tester.pumpAndSettle();
      verify(() => esb.add(const EditShiftGuardAdded('u2'))).called(1);
      esCtrl.add(esInit.copyWith(affected: const []));
      await tester.pumpAndSettle();
      r3.dispose();
      await esCtrl.close();

      // 4. RotationSetupPage: chip delete, delete slot confirm
      final r4 = await pushPage(tester, const RotationSetupPage(placeId: 'p1'));
      await tester.ensureVisible(find.byTooltip('Delete slot').first);
      await tester.tap(find.byTooltip('Delete slot').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      verify(() => rsb.add(const RotationSetupSlotDeleted('s0'))).called(1);
      await tester.ensureVisible(find.byType(InputChip).first);
      await tester.tap(
        find.descendant(
          of: find.byType(InputChip).first,
          matching: find.byType(Icon),
        ),
      );
      await tester.pumpAndSettle();
      verify(() => rsb.add(const RotationSetupGuardUnassigned('u1'))).called(1);
      r4.dispose();

      // 5. AdminUsersPage: search, filter, Add user, Edit details, Mark available on inactive
      final r5 = await pushPage(tester, const AdminUsersPage());
      await tester.enterText(find.byType(TextField), '0922');
      verify(() => aub.add(const AdminUsersQueryChanged('0922'))).called(1);
      await tester.tap(find.text('Active (0)'));
      verify(
        () => aub.add(const AdminUsersFilterChanged(UserFilter.active)),
      ).called(1);
      await tester.tap(find.byType(Switch));
      verify(
        () => aub.add(
          const AdminUserActiveUpdated(
            item: UserAdminItem(u2, 0),
            active: true,
          ),
        ),
      ).called(1);
      await tester.tap(find.text('Add user'));
      await tester.pumpAndSettle();
      r5.dispose();

      // 6. TimeZonePage non-loading initial build covers _seeded lines
      final r6 = await pushPage(tester, const TimeZonePage());
      expect(find.byType(TextField), findsOneWidget);
      r6.dispose();
    },
  );
}
