import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/members/domain/entities/membership.dart';
import 'package:rond/features/members/domain/repositories/members_repository.dart';
import 'package:rond/features/places/domain/entities/place.dart';
import 'package:rond/features/places/domain/entities/slot.dart';
import 'package:rond/features/places/domain/repositories/places_repository.dart';
import 'package:rond/features/schedule/domain/entities/time_range.dart';
import 'package:rond/features/schedule/domain/entities/night_view.dart';
import 'package:rond/features/schedule/domain/entities/rotation_generator.dart';
import 'package:rond/features/schedule/domain/repositories/schedule_repository.dart';
import 'package:rond/features/schedule/domain/entities/rotation_preview.dart';
import 'package:rond/features/schedule/domain/entities/schedule_data.dart';
import 'package:rond/features/schedule/domain/usecases/apply_rotation.dart';
import 'package:rond/features/schedule/domain/usecases/delete_shift.dart';
import 'package:rond/features/schedule/domain/usecases/preview_rotation.dart';
import 'package:rond/features/schedule/domain/usecases/save_shift.dart';
import 'package:rond/features/schedule/domain/usecases/watch_edit_shift_data.dart';
import 'package:rond/features/schedule/domain/usecases/watch_guard_picker.dart';
import 'package:rond/features/schedule/domain/usecases/watch_schedule_data.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:rond/features/sync/domain/usecases/sync_snapshot.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import '../../../../helpers/fake_clock.dart';

class _MockPlaces extends Mock implements PlacesRepository {}

class _MockMembers extends Mock implements MembersRepository {}

class _MockSchedule extends Mock implements ScheduleRepository {}

class _MockSync extends Mock implements SyncSnapshot {}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  late _MockPlaces places;
  late _MockMembers members;
  late _MockSchedule schedule;
  late _MockSync sync;
  late TimezoneCommunityTime time;

  setUp(() {
    places = _MockPlaces();
    members = _MockMembers();
    schedule = _MockSchedule();
    sync = _MockSync();
    time = TimezoneCommunityTime('Africa/Nairobi');
    when(() => sync()).thenAnswer((_) async => Ok(DateTime.utc(2026, 11, 25)));
  });

  test(
    'SHF-2 SaveShift validates end > start and resyncs on success',
    () async {
      final save = SaveShift(schedule, sync);
      final t0 = DateTime.utc(2026, 11, 26, 2);

      final invalid = await save(
        shiftId: 's1',
        start: t0,
        end: t0,
        guardIds: const ['u1'],
      );
      expect((invalid as Err<void>).failure, isA<ValidationFailure>());

      when(
        () => schedule.saveShift(
          shiftId: 's1',
          start: t0,
          end: t0.add(const Duration(hours: 2)),
          guardIds: const ['u1'],
        ),
      ).thenAnswer((_) async => const Ok<void>(null));

      final valid = await save(
        shiftId: 's1',
        start: t0,
        end: t0.add(const Duration(hours: 2)),
        guardIds: const ['u1'],
      );
      expect(valid, isA<Ok<void>>());
      verify(() => sync()).called(1);
    },
  );

  test(
    'SHF-8 WatchGuardPicker lists own guards first then other places with home names',
    () async {
      const u1 = AppUser(
        id: 'u1',
        name: 'Local',
        phone: '1',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const u2 = AppUser(
        id: 'u2',
        name: 'Other',
        phone: '2',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const u3 = AppUser(
        id: 'u3',
        name: 'Inactive',
        phone: '3',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: false,
      );

      when(
        () => members.watchUsers(),
      ).thenAnswer((_) => Stream.value(const [u1, u2, u3]));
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
            placeId: 'p2',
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
        ]),
      );
      when(() => places.watchPlaces()).thenAnswer(
        (_) => Stream.value([
          Place(
            id: 'p1',
            name: 'North',
            guardsPerSlot: 1,
            rotationAnchorDate: DateTime.utc(2026, 11, 1),
          ),
          Place(
            id: 'p2',
            name: 'Market',
            guardsPerSlot: 1,
            rotationAnchorDate: DateTime.utc(2026, 11, 1),
          ),
        ]),
      );

      final picker = await WatchGuardPicker(places, members)('p1').first;
      expect(picker.members, [u1]);
      expect(picker.others, [const OtherGuard(u2, 'Market')]);
    },
  );

  test(
    'ROT-1, BR-1b, SHF-7 PreviewRotation protects in-progress shifts, continues rotation, and spots manual gaps',
    () async {
      // 2026-11-26 04:00 AM EAT (= 01:00 UTC), nightOf = 2026-11-25.
      // Slot 0 (03:00-05:00 EAT) is IN PROGRESS; Slot 1 (05:00-07:00 EAT) starts in 1 hour.
      final clock = FakeClock(DateTime.utc(2026, 11, 26, 1, 0));
      final night0 = DateTime.utc(2026, 11, 25);
      final yesterday = DateTime.utc(2026, 11, 24);
      final place = Place(
        id: 'p1',
        name: 'Market',
        guardsPerSlot: 1,
        rotationAnchorDate: DateTime.utc(2026, 11, 1),
      );
      final slots = [
        const Slot(
          id: 'sl0',
          placeId: 'p1',
          position: 0,
          startTime: Duration(hours: 3),
          startDayOffset: 1,
          durationMinutes: 120,
        ),
        const Slot(
          id: 'sl1',
          placeId: 'p1',
          position: 1,
          startTime: Duration(hours: 5),
          startDayOffset: 1,
          durationMinutes: 120,
        ),
      ];
      const sara = AppUser(
        id: 'sara',
        name: 'Sara',
        phone: '1',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const dan = AppUser(
        id: 'dan',
        name: 'Dan',
        phone: '2',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );

      final priorShifts = [
        // Yesterday night: Sara was in sl0, Dan was in sl1.
        Shift(
          id: 'y0',
          placeId: 'p1',
          slotId: 'sl0',
          nightDate: yesterday,
          start: time.instantFor(
            nightDate: yesterday,
            timeOfDay: const Duration(hours: 3),
            dayOffset: 1,
          ),
          end: time.instantFor(
            nightDate: yesterday,
            timeOfDay: const Duration(hours: 5),
            dayOffset: 1,
          ),
          source: ShiftSource.generated,
          guardIds: const ['sara'],
        ),
        Shift(
          id: 'y1',
          placeId: 'p1',
          slotId: 'sl1',
          nightDate: yesterday,
          start: time.instantFor(
            nightDate: yesterday,
            timeOfDay: const Duration(hours: 5),
            dayOffset: 1,
          ),
          end: time.instantFor(
            nightDate: yesterday,
            timeOfDay: const Duration(hours: 7),
            dayOffset: 1,
          ),
          source: ShiftSource.generated,
          guardIds: const ['dan'],
        ),
        // Shortened manual shift on night + 1 leaving 6:00-7:00 AM uncovered.
        Shift(
          id: 'm1',
          placeId: 'p1',
          slotId: 'sl1',
          nightDate: DateTime.utc(2026, 11, 26),
          start: time.instantFor(
            nightDate: DateTime.utc(2026, 11, 26),
            timeOfDay: const Duration(hours: 5),
            dayOffset: 1,
          ),
          end: time.instantFor(
            nightDate: DateTime.utc(2026, 11, 26),
            timeOfDay: const Duration(hours: 6),
            dayOffset: 1,
          ),
          source: ShiftSource.manual,
          guardIds: const ['sara'],
        ),
      ];

      when(() => places.watchPlaces()).thenAnswer((_) => Stream.value([place]));
      when(
        () => places.watchSlots('p1'),
      ).thenAnswer((_) => Stream.value(slots));
      when(() => members.watchMemberships()).thenAnswer(
        (_) => Stream.value(const [
          Membership(
            id: 'ms',
            placeId: 'p1',
            userId: 'sara',
            isCoordinator: false,
            isGuard: true,
            rotationOrder: 0,
          ),
          Membership(
            id: 'md',
            placeId: 'p1',
            userId: 'dan',
            isCoordinator: false,
            isGuard: true,
            rotationOrder: 1,
          ),
        ]),
      );
      when(
        () => members.watchUsers(),
      ).thenAnswer((_) => Stream.value(const [sara, dan]));
      when(
        () => schedule.watchShifts(),
      ).thenAnswer((_) => Stream.value(priorShifts));

      final previewUseCase = PreviewRotation(
        places,
        members,
        schedule,
        RotationGenerator(time),
        NightViewBuilder(const CoverageChecker(), time),
        clock,
      );

      final res = await previewUseCase('p1', nights: 3);
      final preview = (res as Ok<RotationPreview>).value;

      // Night 0's in-progress sl0 (started at 03:00 EAT < 04:00 EAT) must NOT be regenerated!
      expect(
        preview.shifts.any((g) => g.nightDate == night0 && g.slotId == 'sl0'),
        isFalse,
      );
      // Night 0's upcoming sl1 advances Sara from y0 (sl0 -> sl1).
      expect(
        preview.shifts
            .firstWhere((g) => g.nightDate == night0 && g.slotId == 'sl1')
            .guardIds,
        ['sara'],
      );
      // Night 1's manual shift on sl1 stays skipped; shortened manual shift reports uncovered 6:00-7:00 AM.
      expect(
        preview.shifts.any(
          (g) => g.nightDate == DateTime.utc(2026, 11, 26) && g.slotId == 'sl1',
        ),
        isFalse,
      );
      expect(preview.uncoveredCount, greaterThanOrEqualTo(1));
      expect(preview.props, isNotEmpty);
      expect(preview.nights.first.props, isNotEmpty);
      expect(preview.nights.first.lines.first.props, isNotEmpty);
      expect(preview.shifts.first.toJson()['slot_id'], isNotEmpty);
      expect(preview.shifts.first.props, isNotEmpty);

      // ApplyRotation delegates to ScheduleRepository and resyncs
      when(
        () => schedule.replaceGeneratedShifts(
          placeId: 'p1',
          from: preview.from,
          to: preview.to,
          shifts: preview.shifts,
        ),
      ).thenAnswer((_) async => const Ok<void>(null));
      expect(
        await ApplyRotation(schedule, sync)('p1', preview),
        isA<Ok<void>>(),
      );

      // WatchScheduleData and WatchEditShiftData
      final sched = await WatchScheduleData(places, schedule, members)(
        'p1',
      ).first;
      expect(sched!.place, place);
      expect(sched.props, isNotEmpty);
      final editData = await WatchEditShiftData(places, schedule, members)(
        'y0',
      ).first;
      expect(editData.shift!.id, 'y0');
      expect(editData.props, isNotEmpty);

      // Picker props & PreviewRotation error branches
      const picker = GuardPickerData([sara], [OtherGuard(dan, 'North')]);
      expect(picker.props, hasLength(2));
      expect(picker.others.first.props, [dan, 'North']);

      when(
        () => places.watchPlaces(),
      ).thenAnswer((_) => Stream.value(const []));
      expect(
        (await previewUseCase('missing') as Err<RotationPreview>).failure,
        isA<ValidationFailure>(),
      );

      when(() => places.watchPlaces()).thenAnswer((_) => Stream.value([place]));
      when(
        () => places.watchSlots('p1'),
      ).thenAnswer((_) => Stream.value(const []));
      expect(
        (await previewUseCase('p1') as Err<RotationPreview>).failure,
        isA<ValidationFailure>(),
      );
    },
  );

  test(
    'ROT-1 PreviewRotation at 10:00 AM EAT starts on tonight and advances yesterday BR-1b continuity',
    () async {
      // 2026-11-26 10:00 AM EAT (07:00 UTC), after 2026-11-25 6:00 PM - 6:00 AM watch finished.
      final clock = FakeClock(DateTime.utc(2026, 11, 26, 7, 0));
      final yesterday = DateTime.utc(2026, 11, 25);
      final tonight = DateTime.utc(2026, 11, 26);
      final place = Place(
        id: 'p1',
        name: 'Market',
        guardsPerSlot: 1,
        rotationAnchorDate: DateTime.utc(2026, 11, 1),
      );
      final slots = [
        const Slot(
          id: 'sl0',
          placeId: 'p1',
          position: 0,
          startTime: Duration(hours: 18),
          startDayOffset: 0,
          durationMinutes: 360,
        ),
        const Slot(
          id: 'sl1',
          placeId: 'p1',
          position: 1,
          startTime: Duration(hours: 0),
          startDayOffset: 1,
          durationMinutes: 360,
        ),
      ];
      const sara = AppUser(
        id: 'sara',
        name: 'Sara',
        phone: '1',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const dan = AppUser(
        id: 'dan',
        name: 'Dan',
        phone: '2',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );

      final priorShifts = [
        Shift(
          id: 'y0',
          placeId: 'p1',
          slotId: 'sl0',
          nightDate: yesterday,
          start: time.instantFor(
            nightDate: yesterday,
            timeOfDay: const Duration(hours: 18),
            dayOffset: 0,
          ),
          end: time.instantFor(
            nightDate: yesterday,
            timeOfDay: const Duration(hours: 0),
            dayOffset: 1,
          ),
          source: ShiftSource.generated,
          guardIds: const ['sara'],
        ),
        Shift(
          id: 'y1',
          placeId: 'p1',
          slotId: 'sl1',
          nightDate: yesterday,
          start: time.instantFor(
            nightDate: yesterday,
            timeOfDay: const Duration(hours: 0),
            dayOffset: 1,
          ),
          end: time.instantFor(
            nightDate: yesterday,
            timeOfDay: const Duration(hours: 6),
            dayOffset: 1,
          ),
          source: ShiftSource.generated,
          guardIds: const ['dan'],
        ),
      ];

      when(() => places.watchPlaces()).thenAnswer((_) => Stream.value([place]));
      when(
        () => places.watchSlots('p1'),
      ).thenAnswer((_) => Stream.value(slots));
      when(() => members.watchMemberships()).thenAnswer(
        (_) => Stream.value(const [
          Membership(
            id: 'ms',
            placeId: 'p1',
            userId: 'sara',
            isCoordinator: false,
            isGuard: true,
            rotationOrder: 0,
          ),
          Membership(
            id: 'md',
            placeId: 'p1',
            userId: 'dan',
            isCoordinator: false,
            isGuard: true,
            rotationOrder: 1,
          ),
        ]),
      );
      when(
        () => members.watchUsers(),
      ).thenAnswer((_) => Stream.value(const [sara, dan]));
      when(
        () => schedule.watchShifts(),
      ).thenAnswer((_) => Stream.value(priorShifts));

      final previewUseCase = PreviewRotation(
        places,
        members,
        schedule,
        RotationGenerator(time),
        NightViewBuilder(const CoverageChecker(), time),
        clock,
      );

      final res = await previewUseCase('p1', nights: 3);
      final preview = (res as Ok<RotationPreview>).value;

      // Full 3 nights starting tonight (2026-11-26), with Sara moved sl0 -> sl1 and Dan sl1 -> sl0.
      expect(preview.nights.first.date, tonight);
      expect(preview.shifts, hasLength(6));
      expect(
        preview.shifts
            .firstWhere((g) => g.nightDate == tonight && g.slotId == 'sl0')
            .guardIds,
        ['dan'],
      );
      expect(
        preview.shifts
            .firstWhere((g) => g.nightDate == tonight && g.slotId == 'sl1')
            .guardIds,
        ['sara'],
      );
    },
  );

  test(
    'ROT-1, USR-1 PreviewRotation excludes inactive guards and honors initialSlotIndexByGuard',
    () async {
      final clock = FakeClock(DateTime.utc(2026, 11, 26, 7, 0));
      final tonight = DateTime.utc(2026, 11, 26);
      final place = Place(
        id: 'p1',
        name: 'market',
        guardsPerSlot: 1,
        rotationAnchorDate: DateTime.utc(2026, 11, 1),
      );
      final slots = [
        const Slot(
          id: 'sl0',
          placeId: 'p1',
          position: 0,
          startTime: Duration(hours: 18),
          startDayOffset: 0,
          durationMinutes: 360,
        ),
        const Slot(
          id: 'sl1',
          placeId: 'p1',
          position: 1,
          startTime: Duration(hours: 0),
          startDayOffset: 1,
          durationMinutes: 360,
        ),
      ];
      const activeGuard = AppUser(
        id: 'u1',
        firstName: 'adane',
        lastName: 'kebede',
        name: 'adane kebede',
        phone: '1',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const inactiveGuard = AppUser(
        id: 'u2',
        firstName: 'mulugeta',
        lastName: 'abebe',
        name: 'mulugeta abebe',
        phone: '2',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: false,
      );
      when(() => places.watchPlaces()).thenAnswer((_) => Stream.value([place]));
      when(
        () => places.watchSlots('p1'),
      ).thenAnswer((_) => Stream.value(slots));
      when(() => members.watchMemberships()).thenAnswer(
        (_) => Stream.value(const [
          Membership(
            id: 'm1',
            placeId: 'p1',
            userId: 'u1',
            isCoordinator: false,
            isGuard: true,
            rotationOrder: 0,
          ),
          Membership(
            id: 'm2',
            placeId: 'p1',
            userId: 'u2',
            isCoordinator: false,
            isGuard: true,
            rotationOrder: 1,
          ),
        ]),
      );
      when(
        () => members.watchUsers(),
      ).thenAnswer((_) => Stream.value(const [activeGuard, inactiveGuard]));
      when(
        () => schedule.watchShifts(),
      ).thenAnswer((_) => Stream.value(const []));

      final previewUseCase = PreviewRotation(
        places,
        members,
        schedule,
        RotationGenerator(time),
        NightViewBuilder(const CoverageChecker(), time),
        clock,
      );
      final res = await previewUseCase(
        'p1',
        nights: 2,
        initialSlotIndexByGuard: const {'u1': 1},
      );
      final preview = (res as Ok<RotationPreview>).value;
      // Active u1 starts in sl1 tonight -> moves to sl0 tomorrow; inactive u2 never scheduled.
      expect(
        preview.shifts
            .firstWhere((g) => g.nightDate == tonight && g.slotId == 'sl1')
            .guardIds,
        ['u1'],
      );
      expect(
        preview.shifts
            .firstWhere((g) => g.nightDate == tonight && g.slotId == 'sl0')
            .guardIds,
        isEmpty,
      );
      expect(preview.nights.first.lines.last.guardNames, ['Adane Kebede']);
    },
  );

  test(
    'ROT-1 PreviewRotation derives paired rotation from today existing shifts when no prior nights exist',
    () async {
      final clock = FakeClock(DateTime.utc(2026, 11, 26, 7, 0));
      final tonight = DateTime.utc(2026, 11, 26);
      final tomorrow = DateTime.utc(2026, 11, 27);
      final place = Place(
        id: 'p1',
        name: 'market',
        guardsPerSlot: 1,
        rotationAnchorDate: DateTime.utc(2026, 11, 1),
      );
      final slots = [
        const Slot(
          id: 'sl0',
          placeId: 'p1',
          position: 0,
          startTime: Duration(hours: 18),
          startDayOffset: 0,
          durationMinutes: 180,
        ),
        const Slot(
          id: 'sl1',
          placeId: 'p1',
          position: 1,
          startTime: Duration(hours: 21),
          startDayOffset: 0,
          durationMinutes: 180,
        ),
      ];
      const abebe = AppUser(
        id: 'abebe',
        name: 'abebe',
        phone: '1',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const kebede = AppUser(
        id: 'kebede',
        name: 'kebede',
        phone: '2',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const mulugeta = AppUser(
        id: 'mulugeta',
        name: 'mulugeta',
        phone: '3',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      final todayShifts = [
        Shift(
          id: 't0',
          placeId: 'p1',
          slotId: 'sl0',
          nightDate: tonight,
          start: time.instantFor(
            nightDate: tonight,
            timeOfDay: const Duration(hours: 18),
            dayOffset: 0,
          ),
          end: time.instantFor(
            nightDate: tonight,
            timeOfDay: const Duration(hours: 21),
            dayOffset: 0,
          ),
          source: ShiftSource.manual,
          guardIds: const ['abebe', 'kebede'],
        ),
        Shift(
          id: 't1',
          placeId: 'p1',
          slotId: 'sl1',
          nightDate: tonight,
          start: time.instantFor(
            nightDate: tonight,
            timeOfDay: const Duration(hours: 21),
            dayOffset: 0,
          ),
          end: time.instantFor(
            nightDate: tomorrow,
            timeOfDay: const Duration(hours: 0),
            dayOffset: 0,
          ),
          source: ShiftSource.generated,
          guardIds: const ['mulugeta'],
        ),
      ];

      when(() => places.watchPlaces()).thenAnswer((_) => Stream.value([place]));
      when(
        () => places.watchSlots('p1'),
      ).thenAnswer((_) => Stream.value(slots));
      when(() => members.watchMemberships()).thenAnswer(
        (_) => Stream.value(const [
          Membership(
            id: 'm1',
            placeId: 'p1',
            userId: 'abebe',
            isCoordinator: false,
            isGuard: true,
            rotationOrder: 0,
          ),
          Membership(
            id: 'm2',
            placeId: 'p1',
            userId: 'kebede',
            isCoordinator: false,
            isGuard: true,
            rotationOrder: 1,
          ),
          Membership(
            id: 'm3',
            placeId: 'p1',
            userId: 'mulugeta',
            isCoordinator: false,
            isGuard: true,
            rotationOrder: 2,
          ),
        ]),
      );
      when(
        () => members.watchUsers(),
      ).thenAnswer((_) => Stream.value(const [abebe, kebede, mulugeta]));
      when(
        () => schedule.watchShifts(),
      ).thenAnswer((_) => Stream.value(todayShifts));

      final previewUseCase = PreviewRotation(
        places,
        members,
        schedule,
        RotationGenerator(time),
        NightViewBuilder(const CoverageChecker(), time),
        clock,
      );
      final res = await previewUseCase('p1', nights: 3);
      final preview = (res as Ok<RotationPreview>).value;
      // Tomorrow: Abebe + Kebede move together from sl0 -> sl1; Mulugeta moves sl1 -> sl0.
      expect(
        preview.shifts
            .firstWhere((g) => g.nightDate == tomorrow && g.slotId == 'sl1')
            .guardIds,
        ['abebe', 'kebede'],
      );
      expect(
        preview.shifts
            .firstWhere((g) => g.nightDate == tomorrow && g.slotId == 'sl0')
            .guardIds,
        ['mulugeta'],
      );
    },
  );

  test('SHF-6 DeleteShift deletes the shift and resyncs on success', () async {
    when(
      () => schedule.deleteShift('sh1'),
    ).thenAnswer((_) async => const Ok<void>(null));
    final delete = DeleteShift(schedule, sync);
    expect(await delete('sh1'), isA<Ok<void>>());
    verify(() => schedule.deleteShift('sh1')).called(1);
    verify(() => sync()).called(1);
  });
}
