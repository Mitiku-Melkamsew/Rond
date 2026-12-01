import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/app/injection.dart';
import 'package:rond/core/theme/app_theme.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/members/domain/entities/membership.dart';
import 'package:rond/features/schedule/domain/entities/affected_guard.dart';
import 'package:rond/features/schedule/domain/entities/schedule_data.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:rond/features/schedule/presentation/blocs/edit_shift_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/edit_shift_event.dart';
import 'package:rond/features/schedule/presentation/blocs/edit_shift_state.dart';
import 'package:rond/features/schedule/presentation/widgets/quick_done_sheet.dart';
import 'package:rond/features/schedule/presentation/widgets/quick_replace_sheet.dart';
import 'package:timezone/data/latest.dart' as tzdata;

class _MockEditShiftBloc extends MockBloc<EditShiftEvent, EditShiftState>
    implements EditShiftBloc {}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  late _MockEditShiftBloc bloc;
  late StreamController<EditShiftState> ctrl;
  late TimezoneCommunityTime time;

  setUp(() async {
    await sl.reset();
    bloc = _MockEditShiftBloc();
    ctrl = StreamController<EditShiftState>.broadcast();
    time = TimezoneCommunityTime('Africa/Nairobi');
    sl.registerFactory<EditShiftBloc>(() => bloc);
  });

  tearDown(() async {
    await ctrl.close();
    await sl.reset();
  });

  testWidgets(
    'QuickReplaceSheet filters Free/other/conflict guards, triggers replace & Done/Undo sheet',
    (tester) async {
      const sara = AppUser(
        id: 'u1',
        name: 'Sara W.',
        phone: '0911000001',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const dawit = AppUser(
        id: 'u2',
        name: 'Dawit K.',
        phone: '0911000002',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const mulu = AppUser(
        id: 'u3',
        name: 'Mulu A.',
        phone: '0911000003',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const abel = AppUser(
        id: 'u4',
        name: 'Abel M.',
        phone: '0911000004',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );

      final start = DateTime.utc(2026, 11, 24, 2);
      final end = DateTime.utc(2026, 11, 24, 4);
      final targetShift = Shift(
        id: 'sh1',
        placeId: 'p1',
        nightDate: DateTime.utc(2026, 11, 23),
        start: start,
        end: end,
        source: ShiftSource.generated,
        guardIds: const ['u1'],
      );
      final dawitOtherShift = Shift(
        id: 'shD',
        placeId: 'p1',
        nightDate: DateTime.utc(2026, 11, 24),
        start: DateTime.utc(2026, 11, 24, 22),
        end: DateTime.utc(2026, 11, 25, 0),
        source: ShiftSource.generated,
        guardIds: const ['u2'],
      );
      final abelOverlap = Shift(
        id: 'shA',
        placeId: 'p2',
        nightDate: DateTime.utc(2026, 11, 23),
        start: start,
        end: end,
        source: ShiftSource.generated,
        guardIds: const ['u4'],
      );

      final data = EditShiftData(
        targetShift,
        [targetShift, dawitOtherShift, abelOverlap],
        const [sara, dawit, mulu, abel],
        const {'p1': 'North Gate', 'p2': 'Market'},
        const [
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
          Membership(
            id: 'm3',
            placeId: 'p2',
            userId: 'u3',
            isCoordinator: false,
            isGuard: true,
          ),
          Membership(
            id: 'm4',
            placeId: 'p2',
            userId: 'u4',
            isCoordinator: false,
            isGuard: true,
          ),
        ],
      );

      final initState = EditShiftState(
        shiftId: 'sh1',
        loading: false,
        initialized: true,
        data: data,
        start: start,
        end: end,
        guardIds: const ['u1'],
      );
      whenListen(bloc, ctrl.stream, initialState: initState);

      QuickReplaceOutcome? captured;
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (ctx, _) => Scaffold(
              body: Column(
                children: [
                  TextButton(
                    onPressed: () async {
                      captured = await showQuickReplaceSheet(
                        ctx,
                        placeId: 'p1',
                        shift: targetShift,
                        replacing: sara,
                      );
                    },
                    child: const Text('OpenReplace'),
                  ),
                  TextButton(
                    onPressed: () async {
                      if (captured != null) {
                        await showQuickDoneSheet(ctx, captured!);
                      }
                    },
                    child: const Text('OpenDone'),
                  ),
                ],
              ),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        RepositoryProvider<CommunityTime>.value(
          value: time,
          child: MaterialApp.router(
            theme: buildAppTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('OpenReplace'));
      await tester.pumpAndSettle();

      expect(find.text("Sara W. can't come"), findsOneWidget);
      expect(find.textContaining('1 shift this week'), findsOneWidget);
      expect(find.textContaining('from Market'), findsOneWidget);
      expect(find.textContaining('On duty at Market'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Dawit');
      await tester.pumpAndSettle();
      expect(find.text('Dawit K.'), findsOneWidget);
      expect(find.text('Mulu A.'), findsNothing);

      await tester.tap(find.text('Dawit K.'));
      verify(
        () => bloc.add(
          const EditShiftQuickReplaced(removeGuardId: 'u1', addGuardId: 'u2'),
        ),
      ).called(1);

      ctrl.add(
        initState.copyWith(
          guardIds: const ['u2'],
          affected: const [
            AffectedRow(
              name: 'Dawit K.',
              phone: '0911000002',
              description: 'Covers 5:00 – 7:00 AM',
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(captured?.rows.first.name, 'Dawit K.');

      await tester.tap(find.text('OpenDone'));
      await tester.pumpAndSettle();
      expect(find.text('Call them now so they know.'), findsOneWidget);
      expect(find.textContaining("Can't come"), findsOneWidget);

      await tester.tap(find.text('Undo'));
      verify(() => bloc.add(const EditShiftGuardsRestored(['u1']))).called(1);
      ctrl.add(initState.copyWith(saving: true));
      await tester.pump();
      ctrl.add(initState.copyWith(saving: false));
      await tester.pumpAndSettle();

      router.dispose();
    },
  );
}
