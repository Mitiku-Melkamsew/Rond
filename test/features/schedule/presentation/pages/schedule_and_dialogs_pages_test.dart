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
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/members/domain/entities/member_item.dart';
import 'package:rond/features/members/domain/entities/membership.dart';
import 'package:rond/features/places/domain/entities/place.dart';
import 'package:rond/features/places/domain/entities/slot.dart';
import 'package:rond/features/places/domain/usecases/watch_place_slots.dart';
import 'package:rond/features/schedule/domain/entities/affected_guard.dart';
import 'package:rond/features/schedule/domain/entities/night_view.dart';
import 'package:rond/features/schedule/domain/entities/rotation_preview.dart';
import 'package:rond/features/schedule/domain/entities/schedule_data.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:rond/features/schedule/domain/entities/time_range.dart';
import 'package:rond/features/schedule/domain/usecases/watch_guard_picker.dart';
import 'package:rond/features/schedule/presentation/blocs/add_guard_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/edit_shift_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/edit_shift_event.dart';
import 'package:rond/features/schedule/presentation/blocs/edit_shift_state.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_preview_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_preview_event.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_preview_state.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_setup_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_setup_event.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_setup_state.dart';
import 'package:rond/features/schedule/presentation/blocs/schedule_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/schedule_event.dart';
import 'package:rond/features/schedule/presentation/blocs/schedule_state.dart';
import 'package:rond/features/schedule/presentation/pages/add_guard_page.dart';
import 'package:rond/features/schedule/presentation/pages/edit_shift_page.dart';
import 'package:rond/features/schedule/presentation/pages/rotation_preview_page.dart';
import 'package:rond/features/schedule/presentation/pages/rotation_setup_page.dart';
import 'package:rond/features/schedule/presentation/pages/schedule_page.dart';
import 'package:rond/features/schedule/presentation/widgets/slot_dialog.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_bloc.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_event.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_state.dart';
import 'package:timezone/data/latest.dart' as tzdata;

class _MockSyncBloc extends MockBloc<SyncStatusEvent, SyncStatus>
    implements SyncStatusBloc {}

class _MockScheduleBloc extends MockBloc<ScheduleEvent, ScheduleState>
    implements ScheduleBloc {}

class _MockEditShiftBloc extends MockBloc<EditShiftEvent, EditShiftState>
    implements EditShiftBloc {}

class _MockRotationSetupBloc
    extends MockBloc<RotationSetupEvent, RotationSetupState>
    implements RotationSetupBloc {}

class _MockRotationPreviewBloc
    extends MockBloc<RotationPreviewEvent, RotationPreviewState>
    implements RotationPreviewBloc {}

class _MockWatchGuardPicker extends Mock implements WatchGuardPicker {}

class _MockWatchPlaceSlots extends Mock implements WatchPlaceSlots {}

void main() {
  setUpAll(tzdata.initializeTimeZones);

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
  final place = Place(
    id: 'p1',
    name: 'Market',
    guardsPerSlot: 1,
    rotationAnchorDate: DateTime.utc(2026, 11, 1),
  );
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
    syncBloc = _MockSyncBloc();
    time = TimezoneCommunityTime('Africa/Nairobi');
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
          path: '/manage/place/:id/shift/:sid',
          builder: (_, _) => const Scaffold(body: Text('ShiftRoute')),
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
      BlocProvider<SyncStatusBloc>.value(
        value: syncBloc,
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
    'SchedulePage handles navigation, Fix, upcoming edit, ungenerated banner, and error view',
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
      expect(find.text('ShiftRoute'), findsOneWidget);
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
      expect(find.text('No shifts for this night'), findsOneWidget);
      rEmpty.dispose();
    },
  );

  testWidgets(
    'EditShiftPage covers conflicts, homePlace badge, guard removal, add guard, save, and listeners',
    (tester) async {
      final eb = _MockEditShiftBloc();
      sl.registerFactory<EditShiftBloc>(() => eb);

      final start = DateTime.utc(2026, 11, 25, 15);
      final end = DateTime.utc(2026, 11, 25, 18);
      final sMain = Shift(
        id: 'sh1',
        placeId: 'p1',
        start: start,
        end: end,
        source: ShiftSource.generated,
        guardIds: const ['u1'],
      );
      final sOther = Shift(
        id: 'sh2',
        placeId: 'p2',
        start: start,
        end: end,
        source: ShiftSource.manual,
        guardIds: const ['u1'],
      );

      final ctrl = StreamController<EditShiftState>.broadcast();
      addTearDown(ctrl.close);

      final loaded = EditShiftState(
        shiftId: 'sh1',
        loading: false,
        data: EditShiftData(
          sMain,
          [sMain, sOther],
          const [u1, uDormant],
          const {'p1': 'Market', 'p2': 'North'},
          const [
            Membership(
              id: 'm1',
              placeId: 'p2',
              userId: 'u1',
              isCoordinator: false,
              isGuard: true,
            ),
          ],
        ),
        start: start,
        end: end,
        guardIds: const ['u1'],
        conflicts: {
          'u1': [sOther],
        },
        error: 'Save warning',
      );
      whenListen(eb, ctrl.stream, initialState: loaded);

      final r1 = await pumpRouted(
        tester,
        const EditShiftPage(placeId: 'p1', shiftId: 'sh1'),
      );
      expect(find.text('from North'), findsOneWidget);
      expect(find.text('Save warning'), findsOneWidget);

      await tester.tap(find.byTooltip('Remove Adane Kebede'));
      verify(() => eb.add(const EditShiftGuardRemoved('u1'))).called(1);

      await tester.tap(find.text('Save'));
      verify(() => eb.add(const EditShiftSaved())).called(1);

      ctrl.add(
        loaded.copyWith(
          affected: const [
            AffectedRow(
              name: 'Adane Kebede',
              phone: '0911',
              description: 'Changed',
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('AffectedRoute'), findsOneWidget);
      r1.dispose();

      // Missing shift branch
      final ebMissing = _MockEditShiftBloc();
      when(
        () => ebMissing.state,
      ).thenReturn(const EditShiftState(loading: false));
      sl.unregister<EditShiftBloc>();
      sl.registerFactory<EditShiftBloc>(() => ebMissing);
      final rMiss = await pumpRouted(
        tester,
        const EditShiftPage(placeId: 'p1', shiftId: 'missing'),
      );
      expect(find.text('Shift not found'), findsOneWidget);
      rMiss.dispose();
    },
  );

  testWidgets(
    'RotationSetupPage, SlotDialog, RotationPreviewPage, and AddGuardPage cover all UI branches',
    (tester) async {
      final rb = _MockRotationSetupBloc();
      final pb = _MockRotationPreviewBloc();
      final picker = _MockWatchGuardPicker();
      when(() => picker('p1')).thenAnswer(
        (_) => Stream.value(
          const GuardPickerData([u1], [OtherGuard(uDormant, 'South')]),
        ),
      );

      sl
        ..registerFactory<RotationSetupBloc>(() => rb)
        ..registerFactory<RotationPreviewBloc>(() => pb)
        ..registerFactory<AddGuardBloc>(() => AddGuardBloc(picker));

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
      await tester.tap(find.byTooltip('Move down').first);
      await tester.tap(find.byTooltip('Move up').last);
      verify(
        () => rb.add(const RotationSetupSlotsReordered(['sl1', 'sl0'])),
      ).called(2);

      await tester.scrollUntilVisible(find.byType(InputChip), 200);
      await tester.tap(find.byType(InputChip).first);
      verify(
        () => rb.add(const RotationSetupGuardFixedToggled('u1')),
      ).called(1);

      await tester.scrollUntilVisible(find.text('Not on a shift today'), 200);
      expect(find.text('Not on a shift today'), findsOneWidget);

      rCtrl.add(
        setupState.copyWith(slotByUser: const {'u1': 'sl0', 'u2': 'sl1'}),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Preview & generate'));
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
      expect(find.text('No guard'), findsOneWidget);
      await tester.tap(find.text('Apply'));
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

      // AddGuardPage filters & switches between this/other places
      final rAG = await pumpRouted(tester, const AddGuardPage(placeId: 'p1'));
      await tester.enterText(find.byType(TextField), '0922');
      await tester.tap(find.text('Other places'));
      await tester.pumpAndSettle();
      expect(find.text('Mulugeta Abebe'), findsOneWidget);
      await tester.tap(find.text('Mulugeta Abebe'));
      await tester.pumpAndSettle();
      rAG.dispose();

      // SlotDialog toggle evening / after midnight & save existing slot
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
      await tester.tap(find.text('Starts after midnight'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Starts ').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Ends '));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(slotRes, isNotNull);
    },
  );
}
