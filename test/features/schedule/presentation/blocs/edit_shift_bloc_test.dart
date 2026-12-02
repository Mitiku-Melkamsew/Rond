import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/schedule/domain/entities/affected_guard.dart';
import 'package:rond/features/schedule/domain/entities/overlap.dart';
import 'package:rond/features/schedule/domain/entities/schedule_data.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:rond/features/schedule/domain/usecases/save_shift.dart';
import 'package:rond/features/schedule/domain/usecases/watch_edit_shift_data.dart';
import 'package:rond/features/schedule/presentation/blocs/edit_shift_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/edit_shift_event.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import '../../../../helpers/fake_clock.dart';

class _MockWatch extends Mock implements WatchEditShiftData {}

class _MockSave extends Mock implements SaveShift {}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  late TimezoneCommunityTime time;
  late _MockWatch watch;
  late _MockSave save;

  setUp(() {
    time = TimezoneCommunityTime('Africa/Nairobi');
    watch = _MockWatch();
    save = _MockSave();
  });

  test('SHF-4 marks past shifts as readOnly and ignores edits', () async {
    final clock = FakeClock(DateTime.utc(2026, 11, 25, 10));
    final ended = Shift(
      id: 'old',
      placeId: 'p1',
      start: clock.now().subtract(const Duration(hours: 4)),
      end: clock.now().subtract(const Duration(hours: 2)),
      source: ShiftSource.generated,
      guardIds: const ['x'],
    );
    when(() => watch('old')).thenAnswer(
      (_) => Stream.value(
        EditShiftData(
          ended,
          [ended],
          const [],
          const {'p1': 'Market'},
          const [],
        ),
      ),
    );

    final bloc = EditShiftBloc(
      watch,
      save,
      const OverlapChecker(),
      const AffectedGuardsCalculator(),
      time,
      clock,
    )..add(const EditShiftStarted('old'));
    await Future<void>.delayed(Duration.zero);

    expect(bloc.state.readOnly, isTrue);
    bloc
      ..add(const EditShiftQuickReplaced(addGuardId: 'y'))
      ..add(const EditShiftSaved());
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.guardIds, ['x']);
    verifyNever(
      () => save(
        shiftId: any(named: 'shiftId'),
        start: any(named: 'start'),
        end: any(named: 'end'),
        guardIds: any(named: 'guardIds'),
      ),
    );

    await bloc.close();
  });

  test(
    'SHF-2, AFF-1 EditShiftBloc supports EditShiftQuickReplaced and EditShiftGuardsRestored',
    () async {
      final clock = FakeClock(DateTime.utc(2026, 11, 25, 10));
      const u1 = AppUser(
        id: 'u1',
        name: 'Sara W.',
        phone: '0911',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const u2 = AppUser(
        id: 'u2',
        name: 'Dawit K.',
        phone: '0912',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );

      final sStart = DateTime.utc(2026, 11, 25, 19);
      final sEnd = DateTime.utc(2026, 11, 25, 22);
      final shift = Shift(
        id: 'sh1',
        placeId: 'p1',
        start: sStart,
        end: sEnd,
        source: ShiftSource.generated,
        guardIds: const ['u1'],
      );
      when(() => watch('sh1')).thenAnswer(
        (_) => Stream.value(
          EditShiftData(shift, [shift], const [u1, u2], const {
            'p1': 'Market',
          }, const []),
        ),
      );
      when(
        () => save(
          shiftId: any(named: 'shiftId'),
          start: any(named: 'start'),
          end: any(named: 'end'),
          guardIds: any(named: 'guardIds'),
        ),
      ).thenAnswer((_) async => const Ok<void>(null));

      final bloc = EditShiftBloc(
        watch,
        save,
        const OverlapChecker(),
        const AffectedGuardsCalculator(),
        time,
        clock,
      )..add(const EditShiftStarted('sh1'));
      await Future<void>.delayed(Duration.zero);

      bloc.add(
        const EditShiftQuickReplaced(removeGuardId: 'u1', addGuardId: 'u2'),
      );
      await Future<void>.delayed(Duration.zero);
      verify(
        () => save(
          shiftId: 'sh1',
          start: sStart,
          end: sEnd,
          guardIds: const ['u2'],
        ),
      ).called(1);
      expect(bloc.state.affected, hasLength(2));

      bloc.add(const EditShiftGuardsRestored(['u1']));
      await Future<void>.delayed(Duration.zero);
      verify(
        () => save(
          shiftId: 'sh1',
          start: sStart,
          end: sEnd,
          guardIds: const ['u1'],
        ),
      ).called(1);

      expect(
        const EditShiftQuickReplaced(
          removeGuardId: 'u1',
          addGuardId: 'u2',
        ).props,
        ['u1', 'u2'],
      );
      expect(const EditShiftGuardsRestored(['u1']).props, [
        const ['u1'],
      ]);
      expect(const EditShiftStarted('s1').props, ['s1']);
      expect(const EditShiftSaved().props, isEmpty);
      await bloc.close();
    },
  );
}
