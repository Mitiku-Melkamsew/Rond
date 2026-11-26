import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/announcements/domain/entities/announcement.dart';
import 'package:rond/features/announcements/domain/repositories/announcements_repository.dart';
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/members/domain/entities/membership.dart';
import 'package:rond/features/members/domain/repositories/members_repository.dart';
import 'package:rond/features/places/domain/entities/duty_resolver.dart';
import 'package:rond/features/places/domain/entities/place.dart';
import 'package:rond/features/places/domain/entities/slot.dart';
import 'package:rond/features/places/domain/entities/place_duty.dart';
import 'package:rond/features/places/domain/repositories/places_repository.dart';
import 'package:rond/features/places/domain/usecases/watch_place_detail.dart';
import 'package:rond/features/places/domain/usecases/watch_place_duties.dart';
import 'package:rond/features/schedule/domain/repositories/schedule_repository.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import '../../../../helpers/fake_clock.dart';

class _MockPlaces extends Mock implements PlacesRepository {}

class _MockSchedule extends Mock implements ScheduleRepository {}

class _MockMembers extends Mock implements MembersRepository {}

class _MockAnnouncements extends Mock implements AnnouncementsRepository {}

void main() {
  setUpAll(tzdata.initializeTimeZones);
  final placeNorth = Place(
    id: 'north',
    name: 'North Gate',
    guardsPerSlot: 1,
    rotationAnchorDate: DateTime.utc(2026, 11, 1),
  );
  final placeMarket = Place(
    id: 'market',
    name: 'Market',
    guardsPerSlot: 1,
    rotationAnchorDate: DateTime.utc(2026, 11, 1),
  );
  const dawit = AppUser(
    id: 'u1',
    name: 'Dawit',
    phone: '0911000001',
    isGeneralAdmin: false,
    hasSmartphone: true,
    isActive: true,
  );

  test(
    'SHF-8 PlaceDutyBuilder resolves home place for cross-place guard (preferring guard role)',
    () {
      const builder = PlaceDutyBuilder(DutyResolver());
      final now = DateTime.utc(2026, 11, 25, 3);
      final shift = Shift(
        id: 's1',
        placeId: 'north',
        start: now.subtract(const Duration(hours: 1)),
        end: now.add(const Duration(hours: 1)),
        source: ShiftSource.manual,
        guardIds: const ['u1'],
      );
      final memberships = [
        const Membership(
          id: 'm1',
          placeId: 'north_other',
          userId: 'u1',
          isCoordinator: true,
          isGuard: false,
        ),
        const Membership(
          id: 'm2',
          placeId: 'market',
          userId: 'u1',
          isCoordinator: false,
          isGuard: true,
          rotationOrder: 0,
        ),
      ];

      final duties = builder.build(
        places: [placeNorth, placeMarket],
        shifts: [shift],
        users: const [dawit],
        memberships: memberships,
        now: now,
      );

      final northDuty = duties.firstWhere((d) => d.place.id == 'north');
      expect(northDuty.onDuty, [
        DutyGuard(user: dawit, shift: shift, fromPlace: 'Market'),
      ]);
      expect(northDuty.props, isNotEmpty);
      expect(northDuty.onDuty.first.props, isNotEmpty);
      expect(placeNorth.props, isNotEmpty);
      expect(
        const Slot(
          id: 's0',
          placeId: 'north',
          position: 0,
          startTime: Duration.zero,
          startDayOffset: 0,
          durationMinutes: 60,
        ).props,
        isNotEmpty,
      );
      expect(dawit.props, isNotEmpty);
      expect(memberships.first.props, isNotEmpty);
    },
  );

  test(
    'DUT-2 WatchPlaceDetail filters place and all-place announcements',
    () async {
      final placesRepo = _MockPlaces();
      final scheduleRepo = _MockSchedule();
      final membersRepo = _MockMembers();
      final annRepo = _MockAnnouncements();
      final clock = FakeClock(DateTime.utc(2026, 11, 25, 1));
      final start = DateTime.utc(2026, 11, 25, 2);
      final end = DateTime.utc(2026, 11, 25, 4);

      when(
        () => placesRepo.watchPlaces(),
      ).thenAnswer((_) => Stream.value([placeNorth, placeMarket]));
      when(
        () => placesRepo.watchAllSlots(),
      ).thenAnswer((_) => Stream.value(const []));
      when(() => scheduleRepo.watchShifts()).thenAnswer(
        (_) => Stream.value([
          Shift(
            id: 's1',
            placeId: 'north',
            start: start,
            end: end,
            source: ShiftSource.generated,
            guardIds: const ['u1'],
          ),
        ]),
      );
      when(
        () => membersRepo.watchUsers(),
      ).thenAnswer((_) => Stream.value(const [dawit]));
      when(
        () => membersRepo.watchMemberships(),
      ).thenAnswer((_) => Stream.value(const []));
      when(() => annRepo.watchAnnouncements()).thenAnswer(
        (_) => Stream.value([
          Announcement(id: 'a1', title: 'All', body: 'b', createdAt: start),
          Announcement(
            id: 'a2',
            placeId: 'north',
            title: 'North',
            body: 'b',
            createdAt: start,
          ),
          Announcement(
            id: 'a3',
            placeId: 'market',
            title: 'Market',
            body: 'b',
            createdAt: start,
          ),
        ]),
      );

      final watchDuties = WatchPlaceDuties(
        placesRepo,
        scheduleRepo,
        membersRepo,
        const PlaceDutyBuilder(DutyResolver()),
        clock,
      );
      final detail = await WatchPlaceDetail(watchDuties, annRepo)(
        'north',
      ).first;
      expect(detail.duty!.place.id, 'north');
      expect(detail.announcements.map((a) => a.id), ['a1', 'a2']);
    },
  );

  test(
    'DUT-4 WatchPlaceDuties recomputes automatically at the exact shift end boundary',
    () {
      fakeAsync((async) {
        final placesRepo = _MockPlaces();
        final scheduleRepo = _MockSchedule();
        final membersRepo = _MockMembers();
        final start = DateTime.utc(2026, 11, 25, 2);
        final end = DateTime.utc(2026, 11, 25, 4);
        final clock = FakeClock(DateTime.utc(2026, 11, 25, 3, 59));

        when(
          () => placesRepo.watchPlaces(),
        ).thenAnswer((_) => Stream.value([placeNorth]));
        when(
          () => placesRepo.watchAllSlots(),
        ).thenAnswer((_) => Stream.value(const []));
        when(() => scheduleRepo.watchShifts()).thenAnswer(
          (_) => Stream.value([
            Shift(
              id: 's1',
              placeId: 'north',
              start: start,
              end: end,
              source: ShiftSource.generated,
              guardIds: const ['u1'],
            ),
          ]),
        );
        when(
          () => membersRepo.watchUsers(),
        ).thenAnswer((_) => Stream.value(const [dawit]));
        when(
          () => membersRepo.watchMemberships(),
        ).thenAnswer((_) => Stream.value(const []));

        final watch = WatchPlaceDuties(
          placesRepo,
          scheduleRepo,
          membersRepo,
          const PlaceDutyBuilder(DutyResolver()),
          clock,
        );
        final emissions = <List<PlaceDuty>>[];
        final sub = watch().listen(emissions.add);

        async.flushMicrotasks();
        expect(emissions.length, 1);
        expect(emissions.last.first.onDuty, hasLength(1));

        clock.advance(const Duration(minutes: 1)); // now == 04:00 (shift end)
        async.elapse(const Duration(minutes: 1));
        expect(emissions.length, 2);
        expect(emissions.last.first.onDuty, isEmpty);

        sub.cancel();
      });
    },
  );

  test(
    'DUT-3 PlaceDutyBuilder marks offDuty during daytime/break and false during unstaffed active watch slot',
    () {
      final time = TimezoneCommunityTime('Africa/Nairobi');
      final builder = PlaceDutyBuilder(const DutyResolver(), time: time);
      const slots = [
        Slot(
          id: 's0',
          placeId: 'north',
          position: 0,
          startTime: Duration(hours: 18),
          startDayOffset: 0,
          durationMinutes: 180,
        ),
        Slot(
          id: 's1',
          placeId: 'north',
          position: 1,
          startTime: Duration(hours: 22),
          startDayOffset: 0,
          durationMinutes: 480,
        ),
      ];

      // 3:00 PM EAT (12:00 UTC) -> daytime outside slots -> offDuty is true
      final dayDuty = builder.build(
        places: [placeNorth],
        slots: slots,
        shifts: const [],
        users: const [],
        memberships: const [],
        now: DateTime.utc(2026, 11, 25, 12, 0),
      );
      expect(dayDuty.single.onDuty, isEmpty);
      expect(dayDuty.single.offDuty, isTrue);

      // 9:30 PM EAT (18:30 UTC) -> scheduled break between slots -> offDuty is true
      final breakDuty = builder.build(
        places: [placeNorth],
        slots: slots,
        shifts: const [],
        users: const [],
        memberships: const [],
        now: DateTime.utc(2026, 11, 25, 18, 30),
      );
      expect(breakDuty.single.offDuty, isTrue);

      // 7:00 PM EAT (16:00 UTC) -> inside slot s0 with no guard -> offDuty is false (alert!)
      final slotDuty = builder.build(
        places: [placeNorth],
        slots: slots,
        shifts: const [],
        users: const [],
        memberships: const [],
        now: DateTime.utc(2026, 11, 25, 16, 0),
      );
      expect(slotDuty.single.offDuty, isFalse);
    },
  );
}
