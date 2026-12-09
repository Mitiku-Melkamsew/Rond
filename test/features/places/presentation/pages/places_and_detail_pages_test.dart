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
import 'package:rond/features/auth/domain/entities/current_user.dart';
import 'package:rond/features/auth/domain/entities/permissions.dart';
import 'package:rond/features/auth/presentation/blocs/auth_bloc.dart';
import 'package:rond/features/auth/presentation/blocs/auth_event.dart';
import 'package:rond/features/auth/presentation/blocs/auth_state.dart';
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/places/domain/entities/guard_home_data.dart';
import 'package:rond/features/places/domain/entities/place.dart';
import 'package:rond/features/places/domain/entities/place_duty.dart';
import 'package:rond/features/places/domain/usecases/watch_guard_home.dart';
import 'package:rond/features/places/domain/usecases/watch_place_duties.dart';
import 'package:rond/features/places/presentation/blocs/places_bloc.dart';
import 'package:rond/features/places/presentation/pages/places_page.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_bloc.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_event.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_state.dart';
import 'package:rond/features/sync/presentation/widgets/sync_details_banner.dart';
import 'package:rond/features/sync/presentation/widgets/sync_pill.dart';
import 'package:timezone/data/latest.dart' as tzdata;

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockSyncBloc extends MockBloc<SyncStatusEvent, SyncStatus>
    implements SyncStatusBloc {}

class _MockWatchPlaceDuties extends Mock implements WatchPlaceDuties {}

class _MockWatchGuardHome extends Mock implements WatchGuardHome {}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  late _MockWatchPlaceDuties watchDuties;
  late _MockWatchGuardHome watchGuardHome;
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

  testWidgets('DUT-1 PlacesPage renders empty state without a page sync chip', (
    tester,
  ) async {
    when(() => watchDuties()).thenAnswer((_) => Stream.value(const []));
    await tester.pumpWidget(wrap(const PlacesPage()));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.noPlacesYet), findsOneWidget);
    expect(find.text(AppStrings.tonight), findsOneWidget);
    expect(find.text(AppStrings.offline), findsNothing);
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
        place: Place(id: 'p1', name: 'North Gate'),
        onDuty: [DutyGuard(user: guard, shift: shift)],
        nextShift: null,
        nextGuards: const [],
      );

      when(() => watchDuties()).thenAnswer((_) => Stream.value([duty]));
      await tester.pumpWidget(wrap(const PlacesPage()));
      await tester.pumpAndSettle();

      expect(find.text('North Gate'), findsOneWidget);
      expect(find.textContaining('On duty ·'), findsOneWidget);
      expect(find.text('Daniel T.'), findsOneWidget);
      expect(find.byTooltip('Call Daniel T.'), findsOneWidget);
    },
  );

  testWidgets(
    'DUT-2 PlaceDutyCard expands on tap to reveal Next shift guards and Call coordinator',
    (tester) async {
      const nextGuard = AppUser(
        id: 'u2',
        name: 'Mulu A.',
        phone: '0911000002',
        isGeneralAdmin: false,
        hasSmartphone: false,
        isActive: true,
      );
      const coord = AppUser(
        id: 'c1',
        firstName: 'selam',
        lastName: 'bekele',
        name: 'selam bekele',
        phone: '0911000099',
        isGeneralAdmin: false,
        hasSmartphone: true,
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
      final duty = PlaceDuty(
        place: const Place(id: 'p1', name: 'School Lane'),
        onDuty: const [],
        nextShift: next,
        nextGuards: [DutyGuard(user: nextGuard, shift: next)],
        coordinator: coord,
      );

      when(() => watchDuties()).thenAnswer((_) => Stream.value([duty]));
      await tester.pumpWidget(wrap(const PlacesPage()));
      await tester.pumpAndSettle();

      expect(find.text('School Lane'), findsOneWidget);
      expect(find.text('Call coordinator · Selam'), findsNothing);
      expect(find.text('Mulu A.'), findsNothing);

      await tester.tap(find.text('School Lane'));
      await tester.pumpAndSettle();

      expect(find.text('Call coordinator · Selam'), findsOneWidget);
      expect(find.text('Mulu A.'), findsOneWidget);
    },
  );

  testWidgets(
    'DUT-3, PLC-1 PlacesPage shows Off duty outside watch hours and admin Manage button navigates to hub',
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
        place: const Place(id: 'p1', name: 'East Gate'),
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
      expect(find.byType(FloatingActionButton), findsNothing);

      when(() => authBloc.state).thenReturn(const Authenticated(ga));
      final router = GoRouter(
        initialLocation: '/places',
        routes: [
          GoRoute(
            path: '/places',
            builder: (_, _) => const PlacesPage(),
          ),
          GoRoute(
            path: '/manage/place/:placeId',
            builder: (_, _) => const Scaffold(body: Text('Place hub')),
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
              theme: buildAppTheme(),
              routerConfig: router,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Off duty'), findsOneWidget);
      await tester.tap(find.byTooltip('Manage place'));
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

      expect(find.text('North Gate'), findsOneWidget);
      expect(find.text('With you'), findsOneWidget);
      expect(find.text('Mulugeta Abebe'), findsOneWidget);
      expect(find.text('Unavailable'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Frew Tadesse'), 200);
      expect(find.text('Other places'), findsOneWidget);
      expect(find.text('Frew Tadesse'), findsOneWidget);
    },
  );

  testWidgets(
    'DUT-1 PlacesPage keeps own place in All places right now when next shift is in the future',
    (tester) async {
      final futureStart = DateTime.now().toUtc().add(const Duration(days: 2));
      final futureEnd = futureStart.add(const Duration(hours: 2));
      final futureShift = Shift(
        id: 'sh-future',
        placeId: 'p1',
        start: futureStart,
        end: futureEnd,
        source: ShiftSource.generated,
        guardIds: const ['u1'],
      );
      const onDutyGuard = AppUser(
        id: 'u3',
        firstName: 'abebe',
        lastName: 'bikila',
        name: 'abebe bikila',
        phone: '0911000009',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      final liveShift = Shift(
        id: 'sh-now',
        placeId: 'p1',
        start: DateTime.now().toUtc().subtract(const Duration(hours: 1)),
        end: DateTime.now().toUtc().add(const Duration(hours: 1)),
        source: ShiftSource.generated,
        guardIds: const ['u3'],
      );

      when(() => watchGuardHome()).thenAnswer(
        (_) => Stream.value(
          GuardHomeData(
            todayShift: MyShift(futureShift, 'North Gate', true),
            todayCompanions: const [],
            otherPlacesSameShiftToday: const [],
            upcomingShifts: [MyShift(futureShift, 'North Gate', true)],
          ),
        ),
      );
      when(() => watchDuties()).thenAnswer(
        (_) => Stream.value([
          PlaceDuty(
            place: const Place(id: 'p1', name: 'north gate'),
            onDuty: [DutyGuard(user: onDutyGuard, shift: liveShift)],
            nextShift: null,
            nextGuards: const [],
          ),
        ]),
      );

      await tester.pumpWidget(wrap(const PlacesPage()));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('All places right now'), 200);
      expect(find.text('All places right now'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Abebe Bikila'), 200);
      expect(find.text('Abebe Bikila'), findsOneWidget);
      expect(find.text('North Gate'), findsAtLeastNWidgets(1));
      expect(find.textContaining('On duty ·'), findsOneWidget);
    },
  );

  testWidgets(
    'Tonight hero Next to you renders home.nextShift relief guard, not PlaceDuty.nextShift',
    (tester) async {
      final now = DateTime.now().toUtc();
      final myShift = Shift(
        id: 'sh-mine',
        placeId: 'p1',
        start: now.add(const Duration(hours: 2)),
        end: now.add(const Duration(hours: 4)),
        source: ShiftSource.generated,
        guardIds: const ['u1'],
      );
      final earlierShift = Shift(
        id: 'sh-early',
        placeId: 'p1',
        start: now.add(const Duration(hours: 1)),
        end: now.add(const Duration(hours: 2)),
        source: ShiftSource.generated,
        guardIds: const ['u2'],
      );
      final reliefShift = Shift(
        id: 'sh-relief',
        placeId: 'p1',
        start: now.add(const Duration(hours: 4)),
        end: now.add(const Duration(hours: 6)),
        source: ShiftSource.generated,
        guardIds: const ['u3'],
      );
      const earlierGuard = AppUser(
        id: 'u2',
        name: 'Earlier Guard',
        phone: '0911000002',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const reliefGuard = AppUser(
        id: 'u3',
        name: 'Relief Guard',
        phone: '0911000003',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );

      when(() => watchGuardHome()).thenAnswer(
        (_) => Stream.value(
          GuardHomeData(
            todayShift: MyShift(myShift, 'North Gate', true),
            todayCompanions: const [],
            otherPlacesSameShiftToday: const [],
            upcomingShifts: [MyShift(myShift, 'North Gate', true)],
            nextShift: reliefShift,
            nextGuards: const [reliefGuard],
          ),
        ),
      );
      when(() => watchDuties()).thenAnswer(
        (_) => Stream.value([
          PlaceDuty(
            place: const Place(id: 'p1', name: 'north gate'),
            onDuty: const [],
            nextShift: earlierShift,
            nextGuards: [DutyGuard(user: earlierGuard, shift: earlierShift)],
          ),
        ]),
      );

      await tester.pumpWidget(wrap(const PlacesPage()));
      await tester.pumpAndSettle();

      expect(find.textContaining('Next to you ·'), findsOneWidget);
      expect(find.text('Relief'), findsOneWidget);
      expect(find.text('Earlier'), findsNothing);
    },
  );

  testWidgets(
    'Tonight header places expanded SyncPill between Tonight and Timeline/Account',
    (tester) async {
      const admin = CurrentUser(
        id: 'ga',
        name: 'Admin',
        phone: '0911',
        isGeneralAdmin: true,
        coordinatorPlaceIds: {},
      );
      when(() => authBloc.state).thenReturn(const Authenticated(admin));
      when(() => watchDuties()).thenAnswer((_) => Stream.value(const []));

      await tester.pumpWidget(wrap(const PlacesPage()));
      await tester.pumpAndSettle();

      final tonightRect = tester.getRect(find.text('Tonight'));
      final syncRect = tester.getRect(find.byType(SyncPill));
      final timelineRect = tester.getRect(
        find.byTooltip("Tonight's timeline"),
      );
      final accountRect = tester.getRect(find.byTooltip('Account'));
      final listRect = tester.getRect(find.byType(ListView).first);

      expect(syncRect.left, greaterThan(tonightRect.right));
      expect(timelineRect.left, greaterThanOrEqualTo(syncRect.right + 8));
      expect(accountRect.left, greaterThan(timelineRect.right));
      expect(accountRect.right, closeTo(listRect.right - 20, 0.01));
      expect(syncRect.width, greaterThan(150));
    },
  );

  testWidgets(
    'PlaceDutyCard shows 2 on-duty guards side by side and expands for 3+',
    (tester) async {
      AppUser guard(String id, String name) => AppUser(
        id: id,
        name: name,
        phone: '091100000$id',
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
        guardIds: const ['1', '2', '3'],
      );
      final g1 = guard('1', 'Abebe B.');
      final g2 = guard('2', 'Dawit T.');
      final g3 = guard('3', 'Kebede M.');

      final duty = PlaceDuty(
        place: const Place(id: 'p1', name: 'Main Gate'),
        onDuty: [
          DutyGuard(user: g1, shift: shift),
          DutyGuard(user: g2, shift: shift),
          DutyGuard(user: g3, shift: shift),
        ],
        nextShift: null,
        nextGuards: const [],
      );

      when(() => watchDuties()).thenAnswer((_) => Stream.value([duty]));
      await tester.pumpWidget(wrap(const PlacesPage()));
      await tester.pumpAndSettle();

      expect(find.text('Abebe B.'), findsOneWidget);
      expect(find.text('Dawit T.'), findsOneWidget);
      expect(find.text('Kebede M.'), findsNothing);

      // Verify Abebe B. and Dawit T. sit side by side on the same row.
      final r1 = tester.getRect(find.text('Abebe B.'));
      final r2 = tester.getRect(find.text('Dawit T.'));
      expect((r1.center.dy - r2.center.dy).abs(), lessThan(4));
      expect(r2.left, greaterThan(r1.right));

      await tester.tap(find.text('Main Gate'));
      await tester.pumpAndSettle();
      expect(find.text('Kebede M.'), findsOneWidget);
    },
  );

  testWidgets(
    'SyncDetailsBanner can be cleared by tapping SyncPill again or swiping',
    (tester) async {
      when(() => syncBloc.state).thenReturn(
        SyncStatus(
          isOnline: true,
          lastSyncedAt: DateTime.utc(2026, 11, 25, 10),
          failure: const ServerFailure('Timeout'),
        ),
      );
      when(() => watchDuties()).thenAnswer((_) => Stream.value(const []));

      await tester.pumpWidget(wrap(const PlacesPage()));
      await tester.pumpAndSettle();

      // Auto-visible because failed state needs attention.
      expect(find.byType(SyncDetailsBanner), findsOneWidget);
      expect(find.text('Couldn’t update'), findsOneWidget);

      // Tap SyncPill to close it.
      await tester.tap(find.byType(SyncPill));
      await tester.pumpAndSettle();
      expect(find.text('Couldn’t update'), findsNothing);

      // Tap SyncPill again to reopen it.
      await tester.tap(find.byType(SyncPill));
      await tester.pumpAndSettle();
      expect(find.text('Couldn’t update'), findsOneWidget);

      // Swipe banner horizontally to dismiss it.
      await tester.drag(find.text('Couldn’t update'), const Offset(500, 0));
      await tester.pumpAndSettle();
      expect(find.text('Couldn’t update'), findsNothing);
    },
  );
}
