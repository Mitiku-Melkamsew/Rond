import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/app/injection.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/core/theme/app_theme.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/members/domain/entities/membership.dart';
import 'package:rond/features/members/domain/repositories/members_repository.dart';
import 'package:rond/features/places/domain/entities/place.dart';
import 'package:rond/features/places/domain/entities/slot.dart';
import 'package:rond/features/places/domain/repositories/places_repository.dart';
import 'package:rond/features/schedule/domain/entities/night_rotation_planner.dart';
import 'package:rond/features/schedule/domain/entities/night_view.dart';
import 'package:rond/features/schedule/domain/entities/rotation_preview.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:rond/features/schedule/domain/entities/time_range.dart';
import 'package:rond/features/schedule/domain/repositories/schedule_repository.dart';
import 'package:rond/features/schedule/domain/usecases/apply_night_schedule.dart';
import 'package:rond/features/schedule/domain/usecases/preview_rotation.dart';
import 'package:rond/features/schedule/domain/usecases/reset_to_default_schedule.dart';
import 'package:rond/features/schedule/domain/usecases/watch_night_editor_data.dart';
import 'package:rond/features/schedule/presentation/blocs/night_editor_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/night_editor_event.dart';
import 'package:rond/features/schedule/presentation/pages/night_editor_page.dart';
import 'package:rond/features/sync/domain/usecases/sync_snapshot.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_bloc.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_state.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import '../../../../helpers/fake_clock.dart';

class _MockPlacesRepo extends Mock implements PlacesRepository {}

class _MockMembersRepo extends Mock implements MembersRepository {}

class _MockScheduleRepo extends Mock implements ScheduleRepository {}

class _MockSyncSnapshot extends Mock implements SyncSnapshot {}

class _MockPreviewRotation extends Mock implements PreviewRotation {}

class _MockSyncBloc extends Mock implements SyncStatusBloc {}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  const u1 = AppUser(
    id: 'u1',
    name: 'abebe',
    phone: '0911',
    isGeneralAdmin: false,
    hasSmartphone: true,
    isActive: true,
  );
  const u2 = AppUser(
    id: 'u2',
    name: 'kebede',
    phone: '0922',
    isGeneralAdmin: false,
    hasSmartphone: true,
    isActive: true,
  );
  const place = Place(id: 'p1', name: 'North Gate');
  const slots = [
    Slot(
      id: 'sl0',
      placeId: 'p1',
      position: 0,
      startTime: Duration(hours: 18),
      startDayOffset: 0,
      durationMinutes: 360,
    ),
    Slot(
      id: 'sl1',
      placeId: 'p1',
      position: 1,
      startTime: Duration(hours: 0),
      startDayOffset: 1,
      durationMinutes: 360,
    ),
  ];

  group('NightRotationPlanner', () {
    final time = TimezoneCommunityTime('Africa/Addis_Ababa');
    final planner = NightRotationPlanner(time);
    final night0 = DateTime.utc(2026, 11, 25);

    test(
      'seedDrafts initializes from existing shifts or falls back to default slots',
      () {
        final emptyDrafts = planner.seedDrafts(
          nightShifts: const [],
          slots: slots,
        );
        expect(emptyDrafts, hasLength(2));
        expect(emptyDrafts.first.slotId, 'sl0');

        final seeded = planner.seedDrafts(
          nightShifts: [
            Shift(
              id: 'sh1',
              placeId: 'p1',
              slotId: 'sl1',
              start: time.instantFor(
                nightDate: night0,
                timeOfDay: const Duration(hours: 0),
                dayOffset: 1,
              ),
              end: time.instantFor(
                nightDate: night0,
                timeOfDay: const Duration(hours: 6),
                dayOffset: 1,
              ),
              source: ShiftSource.generated,
              guardIds: const ['u2'],
            ),
            Shift(
              id: 'sh0',
              placeId: 'p1',
              slotId: 'sl0',
              start: time.instantFor(
                nightDate: night0,
                timeOfDay: const Duration(hours: 18),
                dayOffset: 0,
              ),
              end: time.instantFor(
                nightDate: night0,
                timeOfDay: const Duration(hours: 0),
                dayOffset: 1,
              ),
              source: ShiftSource.generated,
              guardIds: const ['u1'],
            ),
          ],
          slots: slots,
        );
        expect(seeded.map((d) => d.slotId), ['sl0', 'sl1']);
        expect(seeded.first.guardIds, ['u1']);
      },
    );

    test('splitEqually divides hours evenly and build rotates forward', () {
      final seeded = planner.seedDrafts(nightShifts: const [], slots: slots);
      final withGuards = [
        seeded[0].copyWith(guardIds: const ['u1']),
        seeded[1].copyWith(guardIds: const ['u2']),
      ];
      final split3 = planner.splitEqually(current: withGuards, count: 3);
      expect(split3, hasLength(3));
      expect(split3.fold<int>(0, (sum, d) => sum + d.durationMinutes), 720);
      expect(split3[0].guardIds, ['u1']);
      expect(split3[1].guardIds, ['u2']);
      expect(split3[2].guardIds, isEmpty);

      final singleOnly = planner.build(
        fromNight: night0,
        drafts: withGuards,
        applyForward: false,
      );
      expect(singleOnly, hasLength(2));
      expect(singleOnly.every((s) => s.source == ShiftSource.manual), isTrue);

      final rolling = planner.build(
        fromNight: night0,
        drafts: withGuards,
        applyForward: true,
        nights: 2,
      );
      expect(rolling, hasLength(4));
      expect(rolling[0].source, ShiftSource.manual);
      expect(rolling[0].guardIds, ['u1']);
      expect(rolling[1].guardIds, ['u2']);
      // Night 1 rotates guards forward: index 0 <- previous index 1 ('u2'), index 1 <- 'u1'.
      expect(rolling[2].source, ShiftSource.generated);
      expect(rolling[2].guardIds, ['u2']);
      expect(rolling[3].guardIds, ['u1']);
    });

    test('moveBoundary keeps shifts contiguous and respects 30 minutes', () {
      final seeded = planner.seedDrafts(nightShifts: const [], slots: slots);
      final moved = planner.moveBoundary(
        current: seeded,
        boundary: 1,
        newMinutes: 1170, // 19:30
      );
      expect(moved.first.durationMinutes, 90);
      expect(moved.last.startTime, const Duration(hours: 19, minutes: 30));
      expect(moved.last.durationMinutes, 630);
      expect(moved.fold<int>(0, (sum, d) => sum + d.durationMinutes), 720);

      // Cannot make the first shift shorter than 30 minutes.
      final clamped = planner.moveBoundary(
        current: seeded,
        boundary: 1,
        newMinutes: 1090,
      );
      expect(clamped.first.durationMinutes, 30);
      expect(clamped.fold<int>(0, (sum, d) => sum + d.durationMinutes), 720);
    });

    test('findCrossPlaceConflicts detects overlaps at other places', () {
      final projected = planner.build(
        fromNight: night0,
        drafts: [
          const NightShiftDraft(
            slotId: 'sl0',
            startTime: Duration(hours: 18),
            startDayOffset: 0,
            durationMinutes: 180,
            guardIds: ['u1'],
          ),
        ],
        applyForward: false,
      );
      final otherPlaceShift = Shift(
        id: 'other1',
        placeId: 'p2',
        start: projected.first.start,
        end: projected.first.end,
        source: ShiftSource.generated,
        guardIds: const ['u1'],
      );
      final conflicts = planner.findCrossPlaceConflicts(
        placeId: 'p1',
        projected: projected,
        allShifts: [otherPlaceShift],
      );
      expect(conflicts, hasLength(1));
      expect(conflicts.single.guardId, 'u1');
      expect(conflicts.single.otherShift.id, 'other1');
    });
  });

  group('ApplyNightSchedule, ResetToDefaultSchedule, WatchNightEditorData', () {
    test(
      'validates inputs, persists overwriteManual shifts, and resets cleanly',
      () async {
        final time = TimezoneCommunityTime('Africa/Addis_Ababa');
        final planner = NightRotationPlanner(time);
        final schedule = _MockScheduleRepo();
        final sync = _MockSyncSnapshot();
        final places = _MockPlacesRepo();
        final members = _MockMembersRepo();
        final preview = _MockPreviewRotation();
        final night = DateTime.utc(2026, 11, 25);

        when(
          () => sync(),
        ).thenAnswer((_) async => Ok(DateTime.utc(2026, 11, 25)));
        when(
          () => schedule.replaceGeneratedShifts(
            placeId: any(named: 'placeId'),
            from: any(named: 'from'),
            to: any(named: 'to'),
            shifts: any(named: 'shifts'),
            overwriteManual: any(named: 'overwriteManual'),
          ),
        ).thenAnswer((_) async => const Ok<void>(null));

        final apply = ApplyNightSchedule(planner, schedule, sync, time);
        expect(
          await apply(
            placeId: 'p1',
            night: night,
            drafts: const [],
            applyForward: false,
          ),
          isA<Err<void>>(),
        );
        expect(
          await apply(
            placeId: 'p1',
            night: night,
            drafts: const [
              NightShiftDraft(
                startTime: Duration(hours: 18),
                startDayOffset: 0,
                durationMinutes: 0,
                guardIds: [],
              ),
            ],
            applyForward: false,
          ),
          isA<Err<void>>(),
        );

        final okApply = await apply(
          placeId: 'p1',
          night: night,
          drafts: const [
            NightShiftDraft(
              startTime: Duration(hours: 18),
              startDayOffset: 0,
              durationMinutes: 180,
              guardIds: ['u1'],
            ),
          ],
          applyForward: true,
          nights: 2,
        );
        expect(okApply, isA<Ok<void>>());
        verify(
          () => schedule.replaceGeneratedShifts(
            placeId: 'p1',
            from: any(named: 'from'),
            to: any(named: 'to'),
            shifts: any(named: 'shifts'),
            overwriteManual: true,
          ),
        ).called(1);

        final reset = ResetToDefaultSchedule(preview, schedule, sync, time);
        when(
          () => preview(
            'p1',
            nights: 30,
            fromNightOverride: night,
            ignoreExistingManual: true,
          ),
        ).thenAnswer((_) async => const Err<RotationPreview>(OfflineFailure()));
        expect(await reset(placeId: 'p1', fromNight: night), isA<Err<void>>());

        when(
          () => preview(
            'p1',
            nights: 30,
            fromNightOverride: night,
            ignoreExistingManual: true,
          ),
        ).thenAnswer(
          (_) async => Ok(
            RotationPreview(
              placeName: 'North Gate',
              nights: const [],
              shifts: [
                GeneratedShift(
                  slotId: 'sl0',
                  start: time.instantFor(
                    nightDate: night,
                    timeOfDay: const Duration(hours: 18),
                    dayOffset: 0,
                  ),
                  end: time.instantFor(
                    nightDate: night,
                    timeOfDay: const Duration(hours: 0),
                    dayOffset: 1,
                  ),
                  guardIds: const ['u1'],
                ),
              ],
              beforeShifts: const [],
              usersById: const {'u1': u1},
              from: DateTime.utc(2026, 11, 25, 12),
              to: DateTime.utc(2026, 12, 25, 12),
              changedCount: 1,
              uncoveredCount: 0,
            ),
          ),
        );
        expect(await reset(placeId: 'p1', fromNight: night), isA<Ok<void>>());

        when(
          () => places.watchPlaces(),
        ).thenAnswer((_) => Stream.value(const [place]));
        when(
          () => places.watchSlots('p1'),
        ).thenAnswer((_) => Stream.value(slots));
        when(
          () => schedule.watchShifts(),
        ).thenAnswer((_) => Stream.value(const []));
        when(
          () => members.watchUsers(),
        ).thenAnswer((_) => Stream.value(const [u1, u2]));
        when(() => members.watchMemberships()).thenAnswer(
          (_) => Stream.value(const [
            Membership(
              id: 'm1',
              placeId: 'p1',
              userId: 'u1',
              isCoordinator: false,
              isGuard: true,
            ),
          ]),
        );
        final data = await WatchNightEditorData(places, members, schedule)(
          'p1',
        ).first;
        expect(data?.activeGuards.map((g) => g.id), ['u1']);
        when(
          () => places.watchSlots('missing'),
        ).thenAnswer((_) => Stream.value(const []));
        expect(
          await WatchNightEditorData(places, members, schedule)(
            'missing',
          ).first,
          isNull,
        );
      },
    );
  });

  group('NightEditorBloc & NightEditorPage', () {
    testWidgets(
      'manages split, reorder, add/remove, conflict warning, and save',
      (tester) async {
        await sl.reset();
        final time = TimezoneCommunityTime('Africa/Addis_Ababa');
        final planner = NightRotationPlanner(time);
        final places = _MockPlacesRepo();
        final members = _MockMembersRepo();
        final schedule = _MockScheduleRepo();
        final sync = _MockSyncSnapshot();
        final syncBloc = _MockSyncBloc();
        final night = DateTime.utc(2026, 11, 25);

        when(() => syncBloc.state).thenReturn(const SyncStatus(isOnline: true));
        when(() => syncBloc.stream).thenAnswer((_) => const Stream.empty());
        when(
          () => places.watchPlaces(),
        ).thenAnswer((_) => Stream.value(const [place]));
        when(
          () => places.watchSlots('p1'),
        ).thenAnswer((_) => Stream.value(slots));
        when(() => schedule.watchShifts()).thenAnswer(
          (_) => Stream.value([
            Shift(
              id: 'conflict',
              placeId: 'p2',
              start: time.instantFor(
                nightDate: night,
                timeOfDay: const Duration(hours: 18),
                dayOffset: 0,
              ),
              end: time.instantFor(
                nightDate: night,
                timeOfDay: const Duration(hours: 0),
                dayOffset: 1,
              ),
              source: ShiftSource.generated,
              guardIds: const ['u1'],
            ),
          ]),
        );
        when(
          () => members.watchUsers(),
        ).thenAnswer((_) => Stream.value(const [u1, u2]));
        when(() => members.watchMemberships()).thenAnswer(
          (_) => Stream.value(const [
            Membership(
              id: 'm1',
              placeId: 'p1',
              userId: 'u1',
              isCoordinator: false,
              isGuard: true,
            ),
            Membership(
              id: 'm2',
              placeId: 'p1',
              userId: 'u2',
              isCoordinator: false,
              isGuard: true,
            ),
          ]),
        );
        when(() => sync()).thenAnswer((_) async => Ok(FakeClock(night).now()));
        when(
          () => schedule.replaceGeneratedShifts(
            placeId: any(named: 'placeId'),
            from: any(named: 'from'),
            to: any(named: 'to'),
            shifts: any(named: 'shifts'),
            overwriteManual: any(named: 'overwriteManual'),
          ),
        ).thenAnswer((_) async => const Ok<void>(null));

        final watchData = WatchNightEditorData(places, members, schedule);
        final apply = ApplyNightSchedule(planner, schedule, sync, time);
        final nights = NightViewBuilder(const CoverageChecker(), time);

        sl.registerFactoryParam<NightEditorBloc, String, DateTime>(
          (placeId, d) => NightEditorBloc(
            watchData,
            planner,
            apply,
            nights,
            time,
            placeId: placeId,
            night: d,
          ),
        );

        await tester.runAsync(() async {
          final bloc = NightEditorBloc(
            watchData,
            planner,
            apply,
            nights,
            time,
            placeId: 'p1',
            night: night,
          )..add(NightEditorStarted(placeId: 'p1', night: night));
          await Future<void>.delayed(Duration.zero);
          bloc.add(const NightEditorGuardToggled(0, 'u1'));
          await Future<void>.delayed(Duration.zero);
          expect(bloc.state.conflictWarnings, isNotEmpty);

          // Moving a boundary keeps the night contiguous.
          bloc.add(const NightEditorBoundaryDragged(1, 30));
          await Future<void>.delayed(Duration.zero);
          expect(bloc.state.drafts.first.durationMinutes, 390);
          expect(bloc.state.drafts.last.durationMinutes, 330);

          // Adding/deleting re-shares the night equally.
          bloc.add(const NightEditorShiftAdded());
          await Future<void>.delayed(Duration.zero);
          expect(bloc.state.drafts, hasLength(3));
          bloc.add(const NightEditorShiftRemoved(2));
          await Future<void>.delayed(Duration.zero);
          expect(bloc.state.drafts, hasLength(2));
          expect(
            bloc.state.drafts.fold<int>(0, (sum, d) => sum + d.durationMinutes),
            720,
          );

          // Reset restores the saved night and clears the conflict by removing
          // the guard that was added only in this session.
          bloc.add(const NightEditorResetRequested());
          await Future<void>.delayed(Duration.zero);
          expect(bloc.state.drafts.first.guardIds, isEmpty);
          expect(bloc.state.conflictWarnings, isEmpty);
          await bloc.close();
        });

        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (ctx, _) => Scaffold(
                body: TextButton(
                  onPressed: () => ctx.push('/night'),
                  child: const Text('GoNight'),
                ),
              ),
            ),
            GoRoute(
              path: '/night',
              builder: (_, _) => NightEditorPage(placeId: 'p1', night: night),
            ),
          ],
        );

        await tester.pumpWidget(
          MultiRepositoryProvider(
            providers: [RepositoryProvider<CommunityTime>.value(value: time)],
            child: BlocProvider<SyncStatusBloc>.value(
              value: syncBloc,
              child: MaterialApp.router(
                theme: buildAppTheme(),
                routerConfig: router,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('GoNight'));
        await tester.pumpAndSettle();

        expect(find.text('Edit night'), findsOneWidget);
        expect(find.text('Shifts (2)'), findsOneWidget);
        expect(find.text('Quick split watch equally'), findsNothing);

        await tester.drag(find.byType(ListView), const Offset(0, -220));
        await tester.pumpAndSettle();
        await tester.tap(find.text('No guard · tap to add').first);
        await tester.pumpAndSettle();
        expect(find.text('Add guard'), findsOneWidget);
        await tester.tap(find.text('Abebe'));
        await tester.pumpAndSettle();
        Navigator.of(
          tester.element(find.text('Shift 1 · 1 of 3 guards')),
        ).pop();
        await tester.pumpAndSettle();
        expect(find.text('Abebe'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Add shift'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Add shift'));
        await tester.pumpAndSettle();
        expect(find.text('Times shared equally'), findsOneWidget);
        tester
            .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
            .clearSnackBars();
        await tester.pumpAndSettle();

        await tester.drag(find.byType(ListView), const Offset(0, 1000));
        await tester.pumpAndSettle();
        expect(find.text('Shifts (3)'), findsOneWidget);
        await tester.tap(find.byTooltip('Delete shift').first);
        await tester.pumpAndSettle();
        expect(find.text('Shifts (2)'), findsOneWidget);
        tester
            .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
            .clearSnackBars();
        await tester.pumpAndSettle();

        expect(find.text('Save'), findsOneWidget);
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(find.text('This night only'), findsOneWidget);
        expect(find.text('This night and coming nights'), findsOneWidget);
        await tester.tap(find.text('This night only'));
        await tester.pumpAndSettle();
        expect(find.text('GoNight'), findsOneWidget);
        verify(
          () => schedule.replaceGeneratedShifts(
            placeId: 'p1',
            from: any(named: 'from'),
            to: any(named: 'to'),
            shifts: any(named: 'shifts'),
            overwriteManual: true,
          ),
        ).called(1);

        router.dispose();
        await sl.reset();
      },
    );
  });
}
