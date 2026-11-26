import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/schedule/domain/entities/affected_guard.dart';
import 'package:rond/features/schedule/domain/entities/overlap.dart';
import 'package:rond/features/schedule/domain/entities/schedule_data.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:rond/features/schedule/domain/usecases/delete_shift.dart';
import 'package:rond/features/schedule/domain/usecases/save_shift.dart';
import 'package:rond/features/schedule/domain/usecases/watch_edit_shift_data.dart';
import 'package:rond/features/schedule/presentation/blocs/edit_shift_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/edit_shift_event.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import '../../../../helpers/fake_clock.dart';

class _MockWatch extends Mock implements WatchEditShiftData {}

class _MockSave extends Mock implements SaveShift {}

class _MockDelete extends Mock implements DeleteShift {}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  late TimezoneCommunityTime time;
  late _MockWatch watch;
  late _MockSave save;
  late _MockDelete deleteShift;

  setUp(() {
    time = TimezoneCommunityTime('Africa/Nairobi');
    watch = _MockWatch();
    save = _MockSave();
    deleteShift = _MockDelete();
  });

  test(
    'SHF-2, SHF-9, AFF-1 anchors cross-midnight pickEnd cleanly, flags conflicts, and computes affected guards',
    () async {
      final clock = FakeClock(DateTime.utc(2026, 11, 25, 10));
      final start = DateTime.utc(2026, 11, 25, 20, 0);
      final end = DateTime.utc(2026, 11, 25, 22, 0);
      final original = Shift(
        id: 'sh1',
        placeId: 'p1',
        start: start,
        end: end,
        source: ShiftSource.generated,
        guardIds: const ['x'],
      );
      final overlapOther = Shift(
        id: 'sh2',
        placeId: 'p2',
        start: DateTime.utc(2026, 11, 25, 20, 30),
        end: DateTime.utc(2026, 11, 25, 21, 30),
        source: ShiftSource.manual,
        guardIds: const ['y'],
      );
      const ux = AppUser(
        id: 'x',
        name: 'Xavier',
        phone: '111',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const uy = AppUser(
        id: 'y',
        name: 'Yonas',
        phone: '222',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );

      when(() => watch('sh1')).thenAnswer(
        (_) => Stream.value(
          EditShiftData(
            original,
            [original, overlapOther],
            const [ux, uy],
            const {'p1': 'Market', 'p2': 'North Gate'},
            const [],
          ),
        ),
      );

      final bloc = EditShiftBloc(
        watch,
        save,
        deleteShift,
        const OverlapChecker(),
        const AffectedGuardsCalculator(),
        time,
        clock,
      )..add(const EditShiftStarted('sh1'));
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.readOnly, isFalse);

      bloc.add(const EditShiftEndPicked(TimeOfDay(hour: 23, minute: 30)));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.end, DateTime.utc(2026, 11, 25, 20, 30));

      bloc.add(const EditShiftEndPicked(TimeOfDay(hour: 2, minute: 0)));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.end, DateTime.utc(2026, 11, 25, 23, 0));

      bloc
        ..add(const EditShiftGuardRemoved('x'))
        ..add(const EditShiftGuardAdded('y'));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.conflicts['y'], [overlapOther]);

      when(
        () => save(
          shiftId: 'sh1',
          start: start,
          end: DateTime.utc(2026, 11, 25, 23, 0),
          guardIds: const ['y'],
        ),
      ).thenAnswer((_) async => const Ok<void>(null));

      bloc.add(const EditShiftSaved());
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.affected, hasLength(2));
      expect(
        bloc.state.affected!.map((r) => r.name),
        containsAll(['Yonas', 'Xavier']),
      );
      expect(
        bloc.state.affected!.firstWhere((r) => r.name == 'Yonas').description,
        startsWith('Added to Market'),
      );
      expect(
        bloc.state.affected!.firstWhere((r) => r.name == 'Xavier').description,
        startsWith('Removed from Market'),
      );

      await bloc.close();
    },
  );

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
      deleteShift,
      const OverlapChecker(),
      const AffectedGuardsCalculator(),
      time,
      clock,
    )..add(const EditShiftStarted('old'));
    await Future<void>.delayed(Duration.zero);

    expect(bloc.state.readOnly, isTrue);
    bloc
      ..add(const EditShiftGuardAdded('y'))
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
    'SHF-2, SHF-6 pickStart anchors on nightDate across midnight and deleteShift notifies affected guards',
    () async {
      final clock = FakeClock(DateTime.utc(2026, 11, 25, 10));
      final night = DateTime.utc(2026, 11, 25);
      final start = DateTime.utc(2026, 11, 25, 22, 0);
      final end = DateTime.utc(2026, 11, 26, 0, 0);
      const ux = AppUser(
        id: 'x',
        name: 'Xavier',
        phone: '111',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      final original = Shift(
        id: 'sh1',
        placeId: 'p1',
        nightDate: night,
        start: start,
        end: end,
        source: ShiftSource.manual,
        guardIds: const ['x'],
      );
      when(() => watch('sh1')).thenAnswer(
        (_) => Stream.value(
          EditShiftData(original, [original], const [ux], const {
            'p1': 'Market',
          }, const []),
        ),
      );
      when(
        () => deleteShift('sh1'),
      ).thenAnswer((_) async => const Ok<void>(null));

      final bloc = EditShiftBloc(
        watch,
        save,
        deleteShift,
        const OverlapChecker(),
        const AffectedGuardsCalculator(),
        time,
        clock,
      )..add(const EditShiftStarted('sh1'));
      await Future<void>.delayed(Duration.zero);

      bloc.add(const EditShiftStartPicked(TimeOfDay(hour: 23, minute: 30)));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.start, DateTime.utc(2026, 11, 25, 20, 30));
      expect(bloc.state.end, DateTime.utc(2026, 11, 25, 22, 30));

      bloc.add(const EditShiftStartPicked(TimeOfDay(hour: 0, minute: 30)));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.start, DateTime.utc(2026, 11, 25, 21, 30));

      bloc.add(const EditShiftDeleted());
      await Future<void>.delayed(Duration.zero);
      verify(() => deleteShift('sh1')).called(1);
      expect(bloc.state.affected, hasLength(1));
      expect(
        bloc.state.affected!.single.description,
        startsWith('Removed from Market'),
      );

      await bloc.close();
    },
  );
}
