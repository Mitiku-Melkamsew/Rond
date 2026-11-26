import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/schedule/domain/entities/affected_guard.dart';
import 'package:rond/features/schedule/domain/entities/rotation_preview.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:rond/features/schedule/domain/usecases/apply_rotation.dart';
import 'package:rond/features/schedule/domain/usecases/preview_rotation.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_preview_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_preview_event.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import '../../../../helpers/fake_clock.dart';

class _MockPreview extends Mock implements PreviewRotation {}

class _MockApply extends Mock implements ApplyRotation {}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test(
    'ROT-1, AFF-1 RotationPreviewBloc loads preview and computes affected guards when applied',
    () async {
      final clock = FakeClock(DateTime.utc(2026, 11, 25, 10));
      final time = TimezoneCommunityTime('Africa/Nairobi');
      final previewUseCase = _MockPreview();
      final applyUseCase = _MockApply();

      final night = DateTime.utc(2026, 11, 25);
      final start = DateTime.utc(2026, 11, 26, 2);
      final end = DateTime.utc(2026, 11, 26, 4);
      const sara = AppUser(
        id: 'sara',
        name: 'Sara',
        phone: '111',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const dan = AppUser(
        id: 'dan',
        name: 'Daniel',
        phone: '222',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );

      final preview = RotationPreview(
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
            guardIds: const ['dan'],
          ),
        ],
        beforeShifts: [
          Shift(
            id: 'old1',
            placeId: 'p1',
            slotId: 'sl0',
            nightDate: night,
            start: start,
            end: end,
            source: ShiftSource.generated,
            guardIds: const ['sara'],
          ),
        ],
        usersById: const {'sara': sara, 'dan': dan},
        from: clock.now(),
        to: start.add(const Duration(seconds: 1)),
        changedCount: 1,
        uncoveredCount: 0,
      );

      when(() => previewUseCase('p1')).thenAnswer((_) async => Ok(preview));
      when(
        () => applyUseCase('p1', preview),
      ).thenAnswer((_) async => const Ok<void>(null));

      final bloc = RotationPreviewBloc(
        previewUseCase,
        applyUseCase,
        const AffectedGuardsCalculator(),
        time,
        clock,
      )..add(const RotationPreviewStarted(placeId: 'p1'));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.loading, isFalse);
      expect(bloc.state.preview, preview);

      bloc.add(const RotationPreviewApplied());
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.affected, hasLength(2));
      expect(
        bloc.state.affected!.map((r) => r.name),
        containsAll(['Daniel', 'Sara']),
      );

      await bloc.close();
    },
  );

  test(
    'AFF-1 RotationPreviewBloc groups affected shifts so each guard appears only once',
    () async {
      final clock = FakeClock(DateTime.utc(2026, 11, 25, 10));
      final time = TimezoneCommunityTime('Africa/Nairobi');
      final previewUseCase = _MockPreview();
      final applyUseCase = _MockApply();

      final night0 = DateTime.utc(2026, 11, 25);
      final night1 = DateTime.utc(2026, 11, 26);
      final s0Start = DateTime.utc(2026, 11, 25, 15);
      final s0End = DateTime.utc(2026, 11, 25, 18);
      final s1Start = DateTime.utc(2026, 11, 26, 15);
      final s1End = DateTime.utc(2026, 11, 26, 18);

      const sara = AppUser(
        id: 'sara',
        name: 'sara abebe',
        phone: '111',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const dan = AppUser(
        id: 'dan',
        name: 'daniel tesfaye',
        phone: '222',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );

      final preview = RotationPreview(
        placeName: 'Market',
        nights: const [],
        shifts: [
          GeneratedShift(
            slotId: 'sl0',
            nightDate: night0,
            start: s0Start,
            end: s0End,
            guardIds: const ['dan'],
          ),
          GeneratedShift(
            slotId: 'sl0',
            nightDate: night1,
            start: s1Start,
            end: s1End,
            guardIds: const ['dan'],
          ),
        ],
        beforeShifts: [
          Shift(
            id: 'old0',
            placeId: 'p1',
            slotId: 'sl0',
            nightDate: night0,
            start: s0Start,
            end: s0End,
            source: ShiftSource.generated,
            guardIds: const ['sara'],
          ),
          Shift(
            id: 'old1',
            placeId: 'p1',
            slotId: 'sl0',
            nightDate: night1,
            start: s1Start,
            end: s1End,
            source: ShiftSource.generated,
            guardIds: const ['sara'],
          ),
        ],
        usersById: const {'sara': sara, 'dan': dan},
        from: clock.now(),
        to: s1End.add(const Duration(seconds: 1)),
        changedCount: 2,
        uncoveredCount: 0,
      );

      when(() => previewUseCase('p1')).thenAnswer((_) async => Ok(preview));
      when(
        () => applyUseCase('p1', preview),
      ).thenAnswer((_) async => const Ok<void>(null));

      final bloc = RotationPreviewBloc(
        previewUseCase,
        applyUseCase,
        const AffectedGuardsCalculator(),
        time,
        clock,
      )..add(const RotationPreviewStarted(placeId: 'p1'));
      await Future<void>.delayed(Duration.zero);
      bloc.add(const RotationPreviewApplied());
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.affected, hasLength(2));
      final names = bloc.state.affected!.map((r) => r.name).toList();
      expect(names, ['Daniel Tesfaye', 'Sara Abebe']);
      expect(bloc.state.affected!.first.description, contains('2 shifts'));

      await bloc.close();
    },
  );
}
