import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/places/domain/entities/place.dart';
import 'package:rond/features/places/domain/entities/slot.dart';
import 'package:rond/features/schedule/domain/entities/night_view.dart';
import 'package:rond/features/schedule/domain/entities/schedule_data.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:rond/features/schedule/domain/entities/time_range.dart';
import 'package:rond/features/schedule/domain/usecases/reset_to_default_schedule.dart';
import 'package:rond/features/schedule/domain/usecases/watch_schedule_data.dart';
import 'package:rond/features/schedule/presentation/blocs/schedule_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/schedule_event.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import '../../../../helpers/fake_clock.dart';

class _MockWatch extends Mock implements WatchScheduleData {}

class _MockReset extends Mock implements ResetToDefaultSchedule {}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test(
    'SHF-1, SHF-7 ScheduleBloc collects uncovered gaps across the next 30 nights and jumps between nights',
    () async {
      final time = TimezoneCommunityTime('Africa/Nairobi');
      final clock = FakeClock(DateTime.utc(2026, 11, 25, 10));
      final watch = _MockWatch();
      final place = Place(id: 'p1', name: 'Market');
      final slots = [
        const Slot(
          id: 'sl0',
          placeId: 'p1',
          position: 0,
          startTime: Duration(hours: 5),
          startDayOffset: 1,
          durationMinutes: 120,
        ),
      ];
      const user = AppUser(
        id: 'u1',
        name: 'Daniel',
        phone: '111',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );

      final n0 = DateTime.utc(2026, 11, 25);
      final n5 = DateTime.utc(2026, 11, 30);
      final shifts = [
        Shift(
          id: 'sh0',
          placeId: 'p1',
          slotId: 'sl0',
          start: time.instantFor(
            nightDate: n0,
            timeOfDay: const Duration(hours: 5),
            dayOffset: 1,
          ),
          end: time.instantFor(
            nightDate: n0,
            timeOfDay: const Duration(hours: 7),
            dayOffset: 1,
          ),
          source: ShiftSource.generated,
          guardIds: const ['u1'],
        ),
        Shift(
          id: 'sh5',
          placeId: 'p1',
          slotId: 'sl0',
          start: time.instantFor(
            nightDate: n5,
            timeOfDay: const Duration(hours: 5),
            dayOffset: 1,
          ),
          end: time.instantFor(
            nightDate: n5,
            timeOfDay: const Duration(hours: 7),
            dayOffset: 1,
          ),
          source: ShiftSource.generated,
          guardIds: const [],
        ),
      ];

      when(() => watch('p1')).thenAnswer(
        (_) => Stream.value(ScheduleData(place, slots, shifts, const [user])),
      );

      final bloc = ScheduleBloc(
        watch,
        NightViewBuilder(const CoverageChecker(), time),
        clock,
      )..add(const ScheduleStarted('p1'));
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.view!.uncovered, isEmpty);
      expect(
        bloc.state.upcomingUncovered.any(
          (u) => u.night == n5 && u.shiftId == 'sh5',
        ),
        isTrue,
      );

      bloc.add(ScheduleNightSelected(n5));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.night, n5);
      expect(bloc.state.view!.uncovered, hasLength(1));

      bloc.add(const ScheduleDaysMoved(-5));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.night, n0);

      await bloc.close();
    },
  );

  test(
    'SHF-7 ScheduleBloc starts on tonight during morning hours, suppresses past gaps, and handles errors',
    () async {
      final time = TimezoneCommunityTime('Africa/Nairobi');
      final clock = FakeClock(DateTime.utc(2026, 11, 26, 7, 0));
      final watch = _MockWatch();
      final place = Place(id: 'p1', name: 'Market');
      final slots = [
        const Slot(
          id: 'sl0',
          placeId: 'p1',
          position: 0,
          startTime: Duration(hours: 18),
          startDayOffset: 0,
          durationMinutes: 720,
        ),
      ];

      when(() => watch('p1')).thenAnswer(
        (_) => Stream.value(ScheduleData(place, slots, const [], const [])),
      );

      final bloc = ScheduleBloc(
        watch,
        NightViewBuilder(const CoverageChecker(), time),
        clock,
      );
      bloc.add(ScheduleNightSelected(DateTime.utc(2026, 11, 27)));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.userNavigated, isTrue);

      final freshBloc = ScheduleBloc(
        watch,
        NightViewBuilder(const CoverageChecker(), time),
        clock,
      )..add(const ScheduleStarted('p1'));
      await Future<void>.delayed(Duration.zero);

      expect(freshBloc.state.night, DateTime.utc(2026, 11, 26));
      expect(freshBloc.state.view!.uncovered, isEmpty);
      expect(freshBloc.state.upcomingUncovered, isEmpty);

      freshBloc.add(ScheduleNightSelected(DateTime.utc(2026, 11, 25)));
      await Future<void>.delayed(Duration.zero);
      expect(freshBloc.state.view!.uncovered, isEmpty);

      when(() => watch('err')).thenAnswer((_) => Stream.error('db fail'));
      final errBloc = ScheduleBloc(
        watch,
        NightViewBuilder(const CoverageChecker(), time),
        clock,
      )..add(const ScheduleStarted('err'));
      await Future<void>.delayed(Duration.zero);
      expect(errBloc.state.error, contains('db fail'));

      final reset = _MockReset();
      when(
        () => reset(
          placeId: any(named: 'placeId'),
          fromNight: any(named: 'fromNight'),
        ),
      ).thenAnswer((_) async => const Ok<void>(null));
      final resetBloc =
          ScheduleBloc(
            watch,
            NightViewBuilder(const CoverageChecker(), time),
            clock,
            reset,
          )..add(
            ScheduleNightResetRequested(
              placeId: 'p1',
              fromNight: DateTime.utc(2026, 11, 26),
            ),
          );
      await Future<void>.delayed(Duration.zero);
      verify(
        () => reset(placeId: 'p1', fromNight: DateTime.utc(2026, 11, 26)),
      ).called(1);
      expect(resetBloc.state.feedback, contains('default'));
      await resetBloc.close();

      await bloc.close();
      await freshBloc.close();
      await errBloc.close();

      final jumpedBloc = ScheduleBloc(
        watch,
        NightViewBuilder(const CoverageChecker(), time),
        clock,
      )..add(ScheduleStarted('p1', initialNight: DateTime.utc(2026, 11, 30)));
      await Future<void>.delayed(Duration.zero);
      expect(jumpedBloc.state.night, DateTime.utc(2026, 11, 30));
      await jumpedBloc.close();
    },
  );
}
