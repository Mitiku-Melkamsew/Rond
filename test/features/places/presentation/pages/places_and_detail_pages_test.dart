import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/app/injection.dart';
import 'package:rond/core/l10n/app_strings.dart';
import 'package:rond/core/theme/app_theme.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/alarms/domain/entities/my_shift.dart';
import 'package:rond/features/announcements/domain/entities/announcement.dart';
import 'package:rond/features/auth/domain/entities/current_user.dart';
import 'package:rond/features/auth/domain/entities/permissions.dart';
import 'package:rond/features/auth/presentation/blocs/auth_bloc.dart';
import 'package:rond/features/auth/presentation/blocs/auth_event.dart';
import 'package:rond/features/auth/presentation/blocs/auth_state.dart';
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/places/domain/entities/guard_home_data.dart';
import 'package:rond/features/places/domain/entities/place.dart';
import 'package:rond/features/places/domain/entities/place_detail_data.dart';
import 'package:rond/features/places/domain/entities/place_duty.dart';
import 'package:rond/features/places/domain/usecases/watch_guard_home.dart';
import 'package:rond/features/places/domain/usecases/watch_place_detail.dart';
import 'package:rond/features/places/domain/usecases/watch_place_duties.dart';
import 'package:rond/features/places/presentation/blocs/place_detail_bloc.dart';
import 'package:rond/features/places/presentation/blocs/places_bloc.dart';
import 'package:rond/features/places/presentation/pages/place_detail_page.dart';
import 'package:rond/features/places/presentation/pages/places_page.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_bloc.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_event.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_state.dart';
import 'package:timezone/data/latest.dart' as tzdata;

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockSyncBloc extends MockBloc<SyncStatusEvent, SyncStatus>
    implements SyncStatusBloc {}

class _MockWatchPlaceDuties extends Mock implements WatchPlaceDuties {}

class _MockWatchGuardHome extends Mock implements WatchGuardHome {}

class _MockWatchPlaceDetail extends Mock implements WatchPlaceDetail {}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  late _MockWatchPlaceDuties watchDuties;
  late _MockWatchGuardHome watchGuardHome;
  late _MockWatchPlaceDetail watchDetail;
  late _MockAuthBloc authBloc;
  late _MockSyncBloc syncBloc;
  late TimezoneCommunityTime time;

  const plainGuard = CurrentUser(
    id: 'u1',
    name: 'Dan',
    phone: '1',
    isGeneralAdmin: false,
    coordinatorPlaceIds: {},
  );

  setUp(() async {
    await sl.reset();
    watchDuties = _MockWatchPlaceDuties();
    watchGuardHome = _MockWatchGuardHome();
    watchDetail = _MockWatchPlaceDetail();
    authBloc = _MockAuthBloc();
    syncBloc = _MockSyncBloc();
    when(() => authBloc.state).thenReturn(const Authenticated(plainGuard));
    when(() => syncBloc.state).thenReturn(const SyncStatus(isOnline: false));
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

    time = TimezoneCommunityTime('Africa/Nairobi');

    sl
      ..registerSingleton<Permissions>(const Permissions())
      ..registerFactory<PlacesBloc>(
        () => PlacesBloc(watchDuties, watchGuardHome),
      )
      ..registerFactory<PlaceDetailBloc>(() => PlaceDetailBloc(watchDetail))
      ..registerSingleton<CommunityTime>(time);
  });

  tearDown(() async {
    await sl.reset();
  });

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

  testWidgets('DUT-1, SYN-4 PlacesPage renders empty state and offline chip', (
    tester,
  ) async {
    when(() => watchDuties()).thenAnswer((_) => Stream.value(const []));
    await tester.pumpWidget(wrap(const PlacesPage()));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.noPlacesYet), findsOneWidget);
    expect(find.text(AppStrings.offline), findsOneWidget);
  });

  testWidgets(
    'DUT-1, CAL-1 PlacesPage renders on-duty place card with Call button',
    (tester) async {
      const guard = AppUser(
        id: 'u1',
        name: 'Daniel T.',
        phone: '0911000001',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      final shift = Shift(
        id: 's1',
        placeId: 'p1',
        start: DateTime.utc(2026, 11, 26, 2),
        end: DateTime.utc(2026, 11, 26, 4),
        source: ShiftSource.generated,
        guardIds: const ['u1'],
      );
      final duty = PlaceDuty(
        place: Place(
          id: 'p1',
          name: 'North Gate',
          guardsPerSlot: 1,
          rotationAnchorDate: DateTime.utc(2026, 11, 1),
        ),
        onDuty: [DutyGuard(user: guard, shift: shift)],
        nextShift: null,
        nextGuards: const [],
      );

      when(() => watchDuties()).thenAnswer((_) => Stream.value([duty]));
      await tester.pumpWidget(wrap(const PlacesPage()));
      await tester.pumpAndSettle();

      expect(find.text('North Gate'), findsOneWidget);
      expect(find.text('Daniel T.'), findsOneWidget);
      expect(find.byTooltip('Call Daniel T.'), findsOneWidget);
    },
  );

  testWidgets(
    'DUT-2, CAL-2 PlaceDetailPage renders no guard on duty, Call next shift sheet, and announcements',
    (tester) async {
      const nextGuard = AppUser(
        id: 'u2',
        name: 'Mulu A.',
        phone: '0911000002',
        isGeneralAdmin: false,
        hasSmartphone: false,
        isActive: true,
      );
      final next = Shift(
        id: 's2',
        placeId: 'p1',
        start: DateTime.utc(2026, 11, 26, 4),
        end: DateTime.utc(2026, 11, 26, 6),
        source: ShiftSource.generated,
        guardIds: const ['u2'],
      );
      final detail = PlaceDetailData(
        duty: PlaceDuty(
          place: Place(
            id: 'p1',
            name: 'School Lane',
            guardsPerSlot: 1,
            rotationAnchorDate: DateTime.utc(2026, 11, 1),
          ),
          onDuty: const [],
          nextShift: next,
          nextGuards: [DutyGuard(user: nextGuard, shift: next)],
        ),
        announcements: [
          Announcement(
            id: 'a1',
            placeId: 'p1',
            title: 'Rain gear',
            body: 'Bring raincoats',
            createdAt: DateTime.utc(2026, 11, 25),
          ),
        ],
      );

      when(() => watchDetail('p1')).thenAnswer((_) => Stream.value(detail));
      await tester.pumpWidget(wrap(const PlaceDetailPage(placeId: 'p1')));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.noGuardOnDuty), findsOneWidget);
      expect(find.text('Mulu A.'), findsOneWidget);
      expect(find.text('Rain gear'), findsOneWidget);
      expect(find.text(AppStrings.callNextShift), findsOneWidget);

      await tester.tap(find.text(AppStrings.callNextShift));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Call Mulu A.'), findsNWidgets(2));
    },
  );

  testWidgets(
    'DUT-3, PLC-1 PlacesPage shows Off duty outside watch hours and Add place FAB only for general admin; PlaceDetailPage shows Manage for admin',
    (tester) async {
      const ga = CurrentUser(
        id: 'ga',
        name: 'Admin',
        phone: '0911',
        isGeneralAdmin: true,
        coordinatorPlaceIds: {},
      );
      final next = Shift(
        id: 's2',
        placeId: 'p1',
        start: DateTime.utc(2026, 11, 26, 15),
        end: DateTime.utc(2026, 11, 26, 18),
        source: ShiftSource.generated,
        guardIds: const [],
      );
      final offDuty = PlaceDuty(
        place: Place(
          id: 'p1',
          name: 'East Gate',
          guardsPerSlot: 1,
          rotationAnchorDate: DateTime.utc(2026, 11, 1),
        ),
        onDuty: const [],
        nextShift: next,
        nextGuards: const [],
        offDuty: true,
      );

      when(() => watchDuties()).thenAnswer((_) => Stream.value([offDuty]));
      await tester.pumpWidget(wrap(const PlacesPage()));
      await tester.pumpAndSettle();
      expect(find.text('Off duty'), findsOneWidget);
      expect(find.text(AppStrings.noGuardOnDuty), findsNothing);
      expect(find.text('Add place'), findsNothing);

      when(() => authBloc.state).thenReturn(const Authenticated(ga));
      await tester.pumpWidget(wrap(const PlacesPage()));
      await tester.pumpAndSettle();
      expect(find.text('Add place'), findsOneWidget);

      final router = GoRouter(
        initialLocation: '/places/p1',
        routes: [
          GoRoute(
            path: '/places/:id',
            builder: (_, s) =>
                PlaceDetailPage(placeId: s.pathParameters['id']!),
          ),
          GoRoute(
            path: '/manage/place/:placeId',
            builder: (_, _) => const Scaffold(body: Text('Place hub')),
          ),
        ],
      );
      when(() => watchDetail('p1')).thenAnswer(
        (_) => Stream.value(
          PlaceDetailData(duty: offDuty, announcements: const []),
        ),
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
              theme: buildAppTheme(),
              routerConfig: router,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Off duty'), findsOneWidget);
      await tester.tap(find.text('Manage'));
      await tester.pumpAndSettle();
      expect(find.text('Place hub'), findsOneWidget);
      router.dispose();
    },
  );

  testWidgets(
    'DUT-1 PlacesPage shows guard shifts, dormant companions, and other places with same shift today',
    (tester) async {
      final start = DateTime.utc(2026, 11, 25, 19);
      final end = DateTime.utc(2026, 11, 25, 21);
      final myShift = Shift(
        id: 'sh1',
        placeId: 'p1',
        nightDate: DateTime.utc(2026, 11, 25),
        start: start,
        end: end,
        source: ShiftSource.generated,
        guardIds: const ['u1', 'u2'],
      );
      const companion = AppUser(
        id: 'u2',
        firstName: 'mulugeta',
        lastName: 'abebe',
        name: 'mulugeta abebe',
        phone: '0911000002',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: false,
      );
      const otherGuard = AppUser(
        id: 'u3',
        firstName: 'frew',
        lastName: 'tadesse',
        name: 'frew tadesse',
        phone: '0911000003',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      final otherShift = Shift(
        id: 'sh2',
        placeId: 'p2',
        nightDate: DateTime.utc(2026, 11, 25),
        start: start,
        end: end,
        source: ShiftSource.generated,
        guardIds: const ['u3'],
      );

      when(() => watchGuardHome()).thenAnswer(
        (_) => Stream.value(
          GuardHomeData(
            todayShift: MyShift(
              myShift,
              'North Gate',
              true,
              companions: const [companion],
            ),
            todayCompanions: const [companion],
            otherPlacesSameShiftToday: [
              OtherPlaceShiftGroup(
                placeId: 'p2',
                placeName: 'East Gate',
                shift: otherShift,
                guards: const [otherGuard],
              ),
            ],
            upcomingShifts: [
              MyShift(
                myShift,
                'North Gate',
                true,
                companions: const [companion],
              ),
            ],
          ),
        ),
      );
      when(() => watchDuties()).thenAnswer((_) => Stream.value(const []));

      await tester.pumpWidget(wrap(const PlacesPage()));
      await tester.pumpAndSettle();

      expect(find.text('My watch today'), findsOneWidget);
      expect(find.text('Mulugeta Abebe'), findsOneWidget);
      expect(find.text('Unavailable'), findsOneWidget);
      expect(find.text('Other places on this watch today'), findsOneWidget);
      expect(find.text('East Gate'), findsOneWidget);
      expect(find.text('Frew Tadesse'), findsOneWidget);
    },
  );
}
