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
import 'package:rond/core/util/run_action.dart';
import 'package:rond/features/auth/domain/entities/current_user.dart';
import 'package:rond/features/auth/domain/entities/permissions.dart';
import 'package:rond/features/auth/presentation/blocs/auth_bloc.dart';
import 'package:rond/features/auth/presentation/blocs/auth_event.dart';
import 'package:rond/features/auth/presentation/blocs/auth_state.dart';
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/members/domain/entities/member_item.dart';
import 'package:rond/features/members/domain/entities/membership.dart';
import 'package:rond/features/places/domain/entities/place.dart';
import 'package:rond/features/places/domain/entities/slot.dart';
import 'package:rond/features/places/domain/usecases/watch_place_slots.dart';
import 'package:rond/features/schedule/domain/entities/night_rotation_planner.dart';
import 'package:rond/features/schedule/domain/entities/night_view.dart';
import 'package:rond/features/schedule/domain/entities/rotation_preview.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:rond/features/schedule/domain/entities/time_range.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_preview_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_preview_event.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_preview_state.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_setup_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_setup_event.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_setup_state.dart';
import 'package:rond/features/schedule/presentation/blocs/schedule_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/schedule_event.dart';
import 'package:rond/features/schedule/presentation/blocs/schedule_state.dart';
import 'package:rond/features/schedule/presentation/pages/rotation_preview_page.dart';
import 'package:rond/features/schedule/presentation/pages/rotation_setup_page.dart';
import 'package:rond/features/schedule/presentation/pages/schedule_page.dart';
import 'package:rond/features/schedule/presentation/widgets/slot_dialog.dart';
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

class _MockRotationSetupBloc
    extends MockBloc<RotationSetupEvent, RotationSetupState>
    implements RotationSetupBloc {}

class _MockRotationPreviewBloc
    extends MockBloc<RotationPreviewEvent, RotationPreviewState>
    implements RotationPreviewBloc {}

class _MockWatchPlaceSlots extends Mock implements WatchPlaceSlots {}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  late _MockAuthBloc authBloc;
  late _MockSyncBloc syncBloc;
  late TimezoneCommunityTime time;

  const u1 = AppUser(
    id: 'u1',
    firstName: 'adane',
    lastName: 'kebede',
    name: 'adane kebede',
    phone: '0911',
    isGeneralAdmin: false,
    hasSmartphone: true,
    isActive: true,
  );
  const uDormant = AppUser(
    id: 'u2',
    firstName: 'mulugeta',
    lastName: 'abebe',
    name: 'mulugeta abebe',
    phone: '0922',
    isGeneralAdmin: false,
    hasSmartphone: false,
    isActive: false,
  );
  final place = Place(id: 'p1', name: 'Market');
  const s0 = Slot(
    id: 'sl0',
    placeId: 'p1',
    position: 0,
    startTime: Duration(hours: 18),
    startDayOffset: 0,
    durationMinutes: 180,
  );
  const s1 = Slot(
    id: 'sl1',
    placeId: 'p1',
    position: 1,
    startTime: Duration(hours: 2),
    startDayOffset: 1,
    durationMinutes: 180,
  );

  setUp(() async {
    await sl.reset();
    authBloc = _MockAuthBloc();
    syncBloc = _MockSyncBloc();
    time = TimezoneCommunityTime('Africa/Nairobi');
    sl.registerLazySingleton<Permissions>(() => const Permissions());
    when(() => authBloc.state).thenReturn(
      const Authenticated(
        CurrentUser(
          id: 'coord',
          name: 'Coord',
          phone: '0910',
          isGeneralAdmin: false,
          coordinatorPlaceIds: {'p1'},
        ),
      ),
    );
    when(() => syncBloc.state).thenReturn(const SyncStatus(isOnline: true));
    expect(_MockWatchPlaceSlots(), isNotNull);
  });

  tearDown(() => sl.reset());

  Future<GoRouter> pumpRouted(WidgetTester tester, Widget child) async {
    final router = GoRouter(
      initialLocation: '/root',
      routes: [
        GoRoute(
          path: '/root',
          builder: (ctx, _) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => ctx.push('/target'),
                child: const Text('Go'),
              ),
            ),
          ),
        ),
        GoRoute(path: '/target', builder: (_, _) => child),
        GoRoute(
          path: '/affected',
          builder: (_, _) => const Scaffold(body: Text('AffectedRoute')),
        ),
        GoRoute(
          path: '/manage/place/:id/night',
          builder: (_, _) => const Scaffold(body: Text('NightRoute')),
        ),
        GoRoute(
          path: '/manage/place/:id/rotation',
          builder: (_, _) => const Scaffold(body: Text('RotSetupRoute')),
        ),
        GoRoute(
          path: '/manage/place/:id/rotation/preview',
          builder: (_, _) => const Scaffold(body: Text('RotPreviewRoute')),
        ),
        GoRoute(
          path: '/manage/place/:id/members',
          builder: (_, _) => const Scaffold(body: Text('MembersRoute')),
        ),
        GoRoute(
          path: '/manage/place/:id/add-guard',
          builder: (ctx, _) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => GoRouter.of(ctx).pop('u2'),
                child: const Text('PickU2'),
              ),
            ),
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
    return router;
  }

  testWidgets(
    'SHF-1 SchedulePage handles navigation, Fix, upcoming edit, ungenerated banner, and error view',
    (tester) async {
      final sb = _MockScheduleBloc();
      sl.registerFactory<ScheduleBloc>(() => sb);

      final night = DateTime.utc(2026, 11, 25);
      final start = DateTime.utc(2026, 11, 25, 15);
      final end = DateTime.utc(2026, 11, 25, 18);
      final shift = Shift(
        id: 'sh1',
        placeId: 'p1',
        start: start,
        end: end,
        source: ShiftSource.manual,
        guardIds: const ['u1', 'u2'],
      );
      final uncoveredShift = Shift(
        id: 'sh2',
        placeId: 'p1',
        start: DateTime.utc(2026, 11, 25, 19),
        end: DateTime.utc(2026, 11, 25, 21),
        source: ShiftSource.generated,
        guardIds: const [],
      );

      when(() => sb.state).thenReturn(
        ScheduleState(
          night: night,
          loading: false,
          place: place,
          hasSlots: true,
          ungeneratedNights: 2,
          view: NightView(
            night: night,
            shifts: [
              ShiftView(shift, const [u1, uDormant]),
              ShiftView(uncoveredShift, const []),
            ],
            uncovered: [TimeRange(start, end)],
          ),
          upcomingUncovered: [
            UncoveredNotice(
              night: DateTime.utc(2026, 11, 27),
              range: TimeRange(start, end),
              shiftId: 'sh1',
            ),
          ],
        ),
      );

      final r1 = await pumpRouted(tester, const SchedulePage(placeId: 'p1'));
      expect(find.text('Edited'), findsOneWidget);
      expect(find.text('Unavailable'), findsOneWidget);
      expect(find.text('Nobody'), findsNWidgets(2));
      await tester.tap(find.byTooltip('Previous night'));
      await tester.tap(find.byTooltip('Next night'));
      verify(() => sb.add(const ScheduleDaysMoved(-1))).called(1);
      verify(() => sb.add(const ScheduleDaysMoved(1))).called(1);

      await tester.tap(find.text('Add guard').first);
      await tester.pumpAndSettle();
      expect(find.text('NightRoute'), findsOneWidget);
      r1.dispose();

      // Error state
      when(() => sb.state).thenReturn(
        ScheduleState(night: night, loading: false, error: 'Cannot load'),
      );
      final rErr = await pumpRouted(tester, const SchedulePage(placeId: 'p1'));
      expect(find.text('Cannot load'), findsOneWidget);
      rErr.dispose();

      // Empty shifts with ungenerated nights notice & Generate CTA
      when(() => sb.state).thenReturn(
        ScheduleState(
          night: night,
          loading: false,
          place: place,
          hasSlots: true,
          ungeneratedNights: 1,
          view: NightView(night: night, shifts: const [], uncovered: const []),
        ),
      );
      final rEmpty = await pumpRouted(
        tester,
        const SchedulePage(placeId: 'p1'),
      );
      expect(find.text('Nothing planned'), findsOneWidget);
      expect(find.text('Edit default shifts'), findsOneWidget);
      rEmpty.dispose();

      // AUD-01: unauthenticated auth state must fail closed on SchedulePage controls.
      when(() => authBloc.state).thenReturn(const Unauthenticated());
      when(() => sb.state).thenReturn(
        ScheduleState(
          night: night,
          loading: false,
          place: place,
          hasSlots: true,
          view: NightView(
            night: night,
            shifts: [
              ShiftView(shift, const [u1]),
              ShiftView(uncoveredShift, const []),
            ],
            uncovered: [TimeRange(start, end)],
          ),
        ),
      );
      final rUnauth = await pumpRouted(
        tester,
        const SchedulePage(placeId: 'p1'),
      );
      expect(find.text('Edit night'), findsNothing);
      expect(find.text('Add guard'), findsNothing);
      rUnauth.dispose();
    },
  );

  testWidgets(
    'ROT-1 RotationSetupPage, SlotDialog, and RotationPreviewPage cover all UI branches',
    (tester) async {
      final rb = _MockRotationSetupBloc();
      final pb = _MockRotationPreviewBloc();

      sl
        ..registerFactory<RotationSetupBloc>(() => rb)
        ..registerFactory<RotationPreviewBloc>(() => pb);

      final rCtrl = StreamController<RotationSetupState>.broadcast();
      addTearDown(rCtrl.close);
      const g1 = MemberItem(
        Membership(
          id: 'm1',
          placeId: 'p1',
          userId: 'u1',
          isCoordinator: false,
          isGuard: true,
          rotationOrder: 0,
        ),
        u1,
        null,
      );
      const g2 = MemberItem(
        Membership(
          id: 'm2',
          placeId: 'p1',
          userId: 'u2',
          isCoordinator: false,
          isGuard: true,
          rotationOrder: 1,
        ),
        uDormant,
        null,
      );
      final setupState = RotationSetupState(
        placeId: 'p1',
        loading: false,
        place: place,
        slots: const [s0, s1],
        activeGuards: const [g1, g2],
        slotByUser: const {'u1': 'sl0'},
        fixedUsers: const {'u1'},
      );
      whenListen(rb, rCtrl.stream, initialState: setupState);

      final router = await pumpRouted(
        tester,
        const RotationSetupPage(placeId: 'p1'),
      );
      await tester.tap(find.text('Save defaults & continue'));
      verify(
        () => rb.add(
          const RotationSetupSlotsApplied([
            NightShiftDraft(
              startTime: Duration(hours: 18),
              startDayOffset: 0,
              durationMinutes: 180,
              guardIds: [],
            ),
            NightShiftDraft(
              startTime: Duration(hours: 2),
              startDayOffset: 1,
              durationMinutes: 180,
              guardIds: [],
            ),
          ]),
        ),
      ).called(1);

      rCtrl.add(setupState.copyWith(slotsApplied: true));
      await tester.pumpAndSettle();
      expect(find.text('Step 2 of 2 · Day 1 guards'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Fix here').first, 200);
      await tester.tap(find.text('Fix here').first);
      verify(
        () => rb.add(const RotationSetupGuardFixedToggled('u1')),
      ).called(1);

      rCtrl.add(
        setupState.copyWith(slotByUser: const {'u1': 'sl0', 'u2': 'sl1'}),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Preview'));
      verify(() => rb.add(const RotationSetupGenerateRequested())).called(1);

      rCtrl.add(
        setupState.copyWith(error: failureText(const OfflineFailure())),
      );
      await tester.pump();
      expect(find.byType(SnackBar), findsOneWidget);

      rCtrl.add(setupState.copyWith(previewLineup: const {'u1': 0}));
      await tester.pumpAndSettle();
      expect(find.text('RotPreviewRoute'), findsOneWidget);
      router.dispose();

      // RotationPreviewPage uncovered & error & apply branches
      final pCtrl = StreamController<RotationPreviewState>.broadcast();
      addTearDown(pCtrl.close);
      final night = DateTime.utc(2026, 11, 25);
      final start = DateTime.utc(2026, 11, 25, 15);
      final end = DateTime.utc(2026, 11, 25, 18);
      final prevState = RotationPreviewState(
        loading: false,
        error: 'Warning',
        preview: RotationPreview(
          placeName: 'Market',
          nights: [
            RotationPreviewNight(
              night,
              [
                RotationPreviewLine(
                  start: start,
                  end: end,
                  guardNames: const [],
                  changed: false,
                ),
              ],
              uncovered: [TimeRange(start, end)],
            ),
          ],
          shifts: const [],
          beforeShifts: const [],
          usersById: const {},
          from: start,
          to: end,
          changedCount: 0,
          uncoveredCount: 1,
        ),
      );
      whenListen(pb, pCtrl.stream, initialState: prevState);
      final rPrev = await pumpRouted(
        tester,
        const RotationPreviewPage(placeId: 'p1'),
      );
      expect(find.text('No guard'), findsNWidgets(2));
      await tester.tap(find.text('Create 30 nights'));
      verify(() => pb.add(const RotationPreviewApplied())).called(1);
      pCtrl.add(
        const RotationPreviewState(
          loading: false,
          preview: null,
          error: 'Fatal',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Fatal'), findsOneWidget);
      rPrev.dispose();

      // SlotDialog inline numeric inputs, duration chips, & after-midnight save
      SlotInput? slotRes;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: Builder(
              builder: (ctx) => TextButton(
                onPressed: () async {
                  slotRes = await showDialog<SlotInput>(
                    context: ctx,
                    builder: (_) => const SlotDialog(existing: s1),
                  );
                },
                child: const Text('OpenSlot'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('OpenSlot'));
      await tester.pumpAndSettle();
      final textFields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      // textFields[0] = Start HH, textFields[1] = Start MM
      await tester.enterText(textFields.at(0), '20');
      await tester.pumpAndSettle();
      await tester.enterText(textFields.at(1), '30');
      await tester.pumpAndSettle();
      await tester.tap(find.text('2h'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Starts after midnight'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(slotRes, isNotNull);
      expect(slotRes!.start, const Duration(hours: 20, minutes: 30));
      expect(slotRes!.minutes, 120);
      expect(slotRes!.offset, 0);
    },
  );
}
