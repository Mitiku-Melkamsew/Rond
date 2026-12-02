import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/alarms/domain/entities/alarm_planner.dart';
import 'package:rond/features/alarms/domain/entities/offline_alarm_override.dart';
import 'package:rond/features/alarms/domain/entities/planned_alarm.dart';
import 'package:rond/features/alarms/domain/repositories/alarm_scheduler.dart';
import 'package:rond/features/alarms/domain/entities/account_data.dart';
import 'package:rond/features/alarms/domain/entities/alarm_settings_data.dart';
import 'package:rond/features/alarms/domain/repositories/alarm_settings_repository.dart';
import 'package:rond/features/alarms/domain/entities/my_shift.dart';
import 'package:rond/features/alarms/domain/usecases/delete_offline_alarm_override.dart';
import 'package:rond/features/alarms/domain/usecases/save_alarm_settings.dart';
import 'package:rond/features/alarms/domain/usecases/save_offline_alarm_override.dart';
import 'package:rond/features/alarms/domain/usecases/schedule_test_alarm.dart';
import 'package:rond/features/alarms/domain/usecases/toggle_shift_alarm.dart';
import 'package:rond/features/alarms/domain/usecases/watch_account.dart';
import 'package:rond/features/alarms/domain/usecases/watch_alarm_settings.dart';
import 'package:rond/features/alarms/domain/usecases/watch_my_shifts.dart';
import 'package:rond/features/alarms/domain/usecases/reschedule_alarms.dart';
import 'package:rond/features/auth/domain/repositories/auth_repository.dart';
import 'package:rond/features/auth/domain/entities/current_user.dart';
import 'package:rond/features/places/domain/entities/place.dart';
import 'package:rond/features/places/domain/repositories/places_repository.dart';
import 'package:rond/features/schedule/domain/repositories/schedule_repository.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:rond/features/sync/domain/repositories/sync_repository.dart';
import 'package:rond/features/sync/domain/usecases/sync_snapshot.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import '../../../../helpers/fake_clock.dart';

class _MockAuth extends Mock implements AuthRepository {}

class _MockSchedule extends Mock implements ScheduleRepository {}

class _MockPlaces extends Mock implements PlacesRepository {}

class _MockSettings extends Mock implements AlarmSettingsRepository {}

class _MockScheduler extends Mock implements AlarmScheduler {}

class _MockSyncRepo extends Mock implements SyncRepository {}

void main() {
  setUpAll(() {
    tzdata.initializeTimeZones();
    registerFallbackValue(const AlarmSettingsData());
    registerFallbackValue(
      OfflineAlarmOverride(
        id: 'fb',
        placeName: 'fb',
        start: DateTime.utc(2026, 11, 25),
      ),
    );
  });

  late _MockAuth auth;
  late _MockSchedule schedule;
  late _MockPlaces places;
  late _MockSettings settings;
  late _MockScheduler scheduler;
  late FakeClock clock;
  late TimezoneCommunityTime time;
  late RescheduleAlarms reschedule;

  setUp(() {
    auth = _MockAuth();
    schedule = _MockSchedule();
    places = _MockPlaces();
    settings = _MockSettings();
    scheduler = _MockScheduler();
    clock = FakeClock(DateTime.utc(2026, 11, 25, 12));
    time = TimezoneCommunityTime('Africa/Nairobi');
    reschedule = RescheduleAlarms(
      auth,
      schedule,
      places,
      settings,
      const AlarmPlanner(),
      scheduler,
      clock,
      time,
    );

    when(() => scheduler.cancelAll()).thenAnswer((_) async {});
    when(() => scheduler.scheduleAll(any())).thenAnswer((_) async {});
    when(
      () => settings.watchOverrides(),
    ).thenAnswer((_) => Stream.value(const []));
  });

  test(
    'ALM-1, ALM-3, ALM-5 RescheduleAlarms cancels existing and schedules upcoming shifts cleanly',
    () async {
      const me = CurrentUser(
        id: 'u1',
        name: 'Daniel',
        phone: '1',
        isGeneralAdmin: false,
        coordinatorPlaceIds: {},
      );
      final tomorrowStart = DateTime.utc(2026, 11, 26, 2, 0); // 5:00 AM EAT
      final tomorrowEnd = DateTime.utc(2026, 11, 26, 4, 0); // 7:00 AM EAT

      when(() => auth.watchCurrentUser()).thenAnswer((_) => Stream.value(me));
      when(() => settings.watch()).thenAnswer(
        (_) => Stream.value(
          const AlarmSettingsData(enabled: true, leadMinutes: 30),
        ),
      );
      when(
        () => places.watchPlaces(),
      ).thenAnswer((_) => Stream.value([Place(id: 'p1', name: 'Market')]));
      when(() => schedule.watchShifts()).thenAnswer(
        (_) => Stream.value([
          Shift(
            id: 'sh1',
            placeId: 'p1',
            start: tomorrowStart,
            end: tomorrowEnd,
            source: ShiftSource.generated,
            guardIds: const ['u1'],
          ),
        ]),
      );

      await reschedule();

      verifyInOrder([
        () => scheduler.cancelAll(),
        () => scheduler.scheduleAll([
          PlannedAlarm(
            shiftId: 'sh1',
            at: tomorrowStart.subtract(const Duration(minutes: 30)),
            title: 'Shift starts soon',
            body: 'Market · 5:00 AM – 7:00 AM',
          ),
        ]),
      ]);
    },
  );

  test(
    'ALM-3 SyncSnapshot runs RescheduleAlarms on success and ignores scheduler errors',
    () async {
      final syncRepo = _MockSyncRepo();
      when(() => syncRepo.sync()).thenAnswer((_) async => Ok(clock.now()));
      when(() => auth.watchCurrentUser()).thenAnswer((_) => Stream.value(null));

      final usecase = SyncSnapshot(syncRepo, reschedule);
      expect(await usecase(), isA<Ok<DateTime>>());
      verify(() => scheduler.cancelAll()).called(1);
    },
  );

  test(
    'ALM-4 ToggleShiftAlarm updates disabledShiftIds and calls RescheduleAlarms',
    () async {
      when(
        () => settings.watch(),
      ).thenAnswer((_) => Stream.value(const AlarmSettingsData()));
      when(() => settings.save(any())).thenAnswer((_) async {});
      when(() => auth.watchCurrentUser()).thenAnswer((_) => Stream.value(null));

      await ToggleShiftAlarm(settings, reschedule)('sh1', on: false);

      verify(
        () => settings.save(const AlarmSettingsData(disabledShiftIds: {'sh1'})),
      ).called(1);
      verify(() => scheduler.cancelAll()).called(1);
    },
  );

  test(
    'ALM-1 default leadMinutes is 10 and allows down to 5 minutes',
    () async {
      expect(const AlarmSettingsData().leadMinutes, 10);
      when(() => settings.save(any())).thenAnswer((_) async {});
      when(() => auth.watchCurrentUser()).thenAnswer((_) => Stream.value(null));
      await SaveAlarmSettings(settings, reschedule)(
        const AlarmSettingsData(enabled: true, leadMinutes: 5),
      );
      verify(
        () => settings.save(
          const AlarmSettingsData(enabled: true, leadMinutes: 5),
        ),
      ).called(1);
    },
  );

  test(
    'MYS-1, ALM-1..4 WatchMyShifts, WatchAlarmSettings, SaveAlarmSettings, WatchAccount, and ScheduleTestAlarm',
    () async {
      const me = CurrentUser(
        id: 'u1',
        name: 'Daniel',
        phone: '1',
        isGeneralAdmin: false,
        coordinatorPlaceIds: {},
      );
      final sSoon = Shift(
        id: 'sh1',
        placeId: 'p1',
        start: clock.now().add(const Duration(hours: 2)),
        end: clock.now().add(const Duration(hours: 4)),
        source: ShiftSource.generated,
        guardIds: const ['u1'],
      );
      final sLater = Shift(
        id: 'sh2',
        placeId: 'p1',
        start: clock.now().add(const Duration(hours: 6)),
        end: clock.now().add(const Duration(hours: 8)),
        source: ShiftSource.generated,
        guardIds: const ['u1'],
      );
      final sPast = Shift(
        id: 'sh0',
        placeId: 'p1',
        start: clock.now().subtract(const Duration(hours: 4)),
        end: clock.now().subtract(const Duration(hours: 2)),
        source: ShiftSource.generated,
        guardIds: const ['u1'],
      );

      when(() => auth.watchCurrentUser()).thenAnswer((_) => Stream.value(me));
      when(
        () => schedule.watchShifts(),
      ).thenAnswer((_) => Stream.value([sLater, sPast, sSoon]));
      when(
        () => places.watchPlaces(),
      ).thenAnswer((_) => Stream.value([Place(id: 'p1', name: 'Market')]));
      when(() => settings.watch()).thenAnswer(
        (_) => Stream.value(const AlarmSettingsData(disabledShiftIds: {'sh2'})),
      );
      when(() => settings.save(any())).thenAnswer((_) async {});

      final myShifts = await WatchMyShifts(
        auth,
        schedule,
        places,
        settings,
        clock,
      )().first;
      expect(myShifts, [
        MyShift(sSoon, 'Market', true),
        MyShift(sLater, 'Market', false),
      ]);
      expect(myShifts.first.props, [sSoon, 'Market', true, const <dynamic>[]]);

      expect(
        await WatchAlarmSettings(settings)().first,
        const AlarmSettingsData(disabledShiftIds: {'sh2'}),
      );

      await SaveAlarmSettings(settings, reschedule)(
        const AlarmSettingsData(leadMinutes: 15),
      );
      verify(
        () => settings.save(const AlarmSettingsData(leadMinutes: 15)),
      ).called(1);

      final acct = await WatchAccount(auth, settings)().first;
      expect(
        acct,
        const AccountData(me, AlarmSettingsData(disabledShiftIds: {'sh2'})),
      );
      expect(acct!.props, [
        me,
        const AlarmSettingsData(disabledShiftIds: {'sh2'}),
      ]);

      await ScheduleTestAlarm(scheduler, clock)();
      verify(
        () => scheduler.scheduleAll([
          PlannedAlarm(
            shiftId: 'test',
            at: clock.now().add(const Duration(minutes: 1)),
            title: 'Test alarm',
            body: 'Rond alarms work on this phone.',
          ),
        ]),
      ).called(1);
    },
  );

  test(
    'OfflineAlarmOverride merges into AlarmPlanner and Save/Delete usecases reschedule',
    () async {
      final shift = Shift(
        id: 'sh1',
        placeId: 'p1',
        start: clock.now().add(const Duration(hours: 3)),
        end: clock.now().add(const Duration(hours: 5)),
        source: ShiftSource.generated,
        guardIds: const ['u1'],
      );
      final shiftOverride = OfflineAlarmOverride(
        id: 'ov-sh1',
        shiftId: 'sh1',
        placeName: 'Gate Shift Custom',
        start: clock.now().add(const Duration(hours: 2)),
      );
      final standalone = OfflineAlarmOverride(
        id: 'ov-extra',
        placeName: 'Extra Watch',
        start: clock.now().add(const Duration(hours: 4)),
      );

      final planned = const AlarmPlanner().plan(
        userId: 'u1',
        shifts: [shift],
        now: clock.now(),
        lead: const Duration(minutes: 10),
        horizon: const Duration(hours: 48),
        disabledShiftIds: const {},
        describe: (_) => 'Default',
        overrides: [shiftOverride, standalone],
        describeOverride: (o) => 'Custom: ${o.placeName}',
      );
      expect(planned, hasLength(2));
      expect(planned.first.shiftId, 'sh1');
      expect(
        planned.first.at,
        shiftOverride.start.subtract(const Duration(minutes: 10)),
      );
      expect(planned.first.body, 'Custom: Gate Shift Custom');
      expect(planned.last.shiftId, 'ov-extra');
      expect(planned.last.title, 'Offline shift alarm');

      when(() => settings.saveOverride(any())).thenAnswer((_) async {});
      when(() => settings.deleteOverride(any())).thenAnswer((_) async {});
      when(() => auth.watchCurrentUser()).thenAnswer((_) => Stream.value(null));

      await SaveOfflineAlarmOverride(settings, reschedule)(standalone);
      verify(() => settings.saveOverride(standalone)).called(1);
      await DeleteOfflineAlarmOverride(settings, reschedule)('ov-extra');
      verify(() => settings.deleteOverride('ov-extra')).called(1);
    },
  );
}
