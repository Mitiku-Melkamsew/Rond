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
import 'package:rond/features/places/domain/entities/slot_draft.dart';
import 'package:rond/features/places/domain/repositories/places_repository.dart';
import 'package:rond/features/places/domain/usecases/create_place.dart';
import 'package:rond/features/places/domain/usecases/delete_place.dart';
import 'package:rond/features/places/domain/usecases/delete_slot.dart';
import 'package:rond/features/places/domain/usecases/reorder_slots.dart';
import 'package:rond/features/places/domain/usecases/replace_slots.dart';
import 'package:rond/features/places/domain/usecases/save_slot.dart';
import 'package:rond/features/places/domain/usecases/update_place.dart';
import 'package:rond/features/places/domain/usecases/watch_place.dart';
import 'package:rond/features/places/domain/usecases/watch_place_admin_items.dart';
import 'package:rond/features/places/domain/usecases/watch_place_slots.dart';
import 'package:rond/features/places/domain/usecases/watch_places.dart';
import 'package:rond/features/schedule/domain/entities/night_view.dart';
import 'package:rond/features/schedule/domain/entities/time_range.dart';
import 'package:rond/features/schedule/domain/repositories/schedule_repository.dart';
import 'package:rond/features/sync/domain/usecases/sync_snapshot.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import '../../../../helpers/fake_clock.dart';

class _MockPlaces extends Mock implements PlacesRepository {}

class _MockMembers extends Mock implements MembersRepository {}

class _MockSchedule extends Mock implements ScheduleRepository {}

class _MockSync extends Mock implements SyncSnapshot {}

void main() {
  setUpAll(() {
    tzdata.initializeTimeZones();
    registerFallbackValue(Duration.zero);
  });

  late _MockPlaces repo;
  late _MockSync sync;

  setUp(() {
    repo = _MockPlaces();
    sync = _MockSync();
    when(() => sync()).thenAnswer((_) async => Ok(DateTime.utc(2026, 11, 25)));
  });

  group('Places use cases', () {
    test(
      'PLC-1 CreatePlace validates inputs, creates place + first slot, and resyncs',
      () async {
        final usecase = CreatePlace(repo, sync);

        final badName = await usecase(
          name: '   ',
          firstSlotStart: const Duration(hours: 3),
          firstSlotMinutes: 120,
        );
        expect((badName as Err<void>).failure, isA<ValidationFailure>());

        final badLen = await usecase(
          name: 'Gate',
          firstSlotStart: const Duration(hours: 3),
          firstSlotMinutes: 0,
        );
        expect((badLen as Err<void>).failure, isA<ValidationFailure>());

        when(
          () => repo.createPlace(name: 'north gate'),
        ).thenAnswer((_) async => const Ok('p1'));
        when(
          () => repo.addSlot(
            placeId: 'p1',
            position: 0,
            startTime: const Duration(hours: 3),
            startDayOffset: 0,
            durationMinutes: 120,
          ),
        ).thenAnswer((_) async => const Ok<void>(null));

        final ok = await usecase(
          name: ' North Gate ',
          firstSlotStart: const Duration(hours: 3),
          firstSlotMinutes: 120,
        );
        expect((ok as Ok<String>).value, 'p1');
        verify(() => sync()).called(1);

        when(
          () => repo.createPlace(name: 'aftermidnight'),
        ).thenAnswer((_) async => const Ok('p1'));
        when(
          () => repo.addSlot(
            placeId: 'p1',
            position: 0,
            startTime: const Duration(hours: 3),
            startDayOffset: 1,
            durationMinutes: 120,
          ),
        ).thenAnswer((_) async => const Ok<void>(null));
        final withOffset = await usecase(
          name: 'AfterMidnight',
          firstSlotStart: const Duration(hours: 3),
          firstSlotDayOffset: 1,
          firstSlotMinutes: 120,
        );
        expect((withOffset as Ok<String>).value, 'p1');
        verify(
          () => repo.addSlot(
            placeId: 'p1',
            position: 0,
            startTime: const Duration(hours: 3),
            startDayOffset: 1,
            durationMinutes: 120,
          ),
        ).called(1);
      },
    );

    test(
      'SRS-3.1 SaveSlot rejects overlapping slots and saves adjacent slots',
      () async {
        final usecase = SaveSlot(repo, sync);
        const existing = Slot(
          id: 's0',
          placeId: 'p1',
          position: 0,
          startTime: Duration(hours: 3),
          startDayOffset: 1,
          durationMinutes: 120,
        );
        when(
          () => repo.watchSlots('p1'),
        ).thenAnswer((_) => Stream.value(const [existing]));

        final overlap = await usecase(
          placeId: 'p1',
          startTime: const Duration(hours: 4),
          startDayOffset: 1,
          durationMinutes: 120,
        );
        expect((overlap as Err<void>).failure, isA<ValidationFailure>());
        verifyNever(
          () => repo.addSlot(
            placeId: any(named: 'placeId'),
            position: any(named: 'position'),
            startTime: any(named: 'startTime'),
            startDayOffset: any(named: 'startDayOffset'),
            durationMinutes: any(named: 'durationMinutes'),
          ),
        );

        when(
          () => repo.addSlot(
            placeId: 'p1',
            position: 1,
            startTime: const Duration(hours: 5),
            startDayOffset: 1,
            durationMinutes: 120,
          ),
        ).thenAnswer((_) async => const Ok<void>(null));

        final adjacent = await usecase(
          placeId: 'p1',
          startTime: const Duration(hours: 5),
          startDayOffset: 1,
          durationMinutes: 120,
        );
        expect(adjacent, isA<Ok<void>>());

        when(
          () => repo.updateSlot(
            id: 's0',
            startTime: const Duration(hours: 3),
            startDayOffset: 1,
            durationMinutes: 90,
          ),
        ).thenAnswer((_) async => const Ok<void>(null));
        expect(
          await usecase(
            placeId: 'p1',
            existing: existing,
            startTime: const Duration(hours: 3),
            startDayOffset: 1,
            durationMinutes: 90,
          ),
          isA<Ok<void>>(),
        );
        expect(
          (await usecase(
                    placeId: 'p1',
                    startTime: Duration.zero,
                    startDayOffset: 2,
                    durationMinutes: 60,
                  )
                  as Err<void>)
              .failure,
          isA<ValidationFailure>(),
        );
      },
    );

    test(
      'PLC-2 ReplaceSlots validates drafts and saves them atomically',
      () async {
        final usecase = ReplaceSlots(repo, sync);

        final empty = await usecase(placeId: 'p1', slots: const []);
        expect((empty as Err<void>).failure, isA<ValidationFailure>());

        const overlapping = [
          SlotDraft(
            id: 's0',
            startTime: Duration(hours: 18),
            startDayOffset: 0,
            durationMinutes: 180,
          ),
          SlotDraft(
            id: 's1',
            startTime: Duration(hours: 20),
            startDayOffset: 0,
            durationMinutes: 180,
          ),
        ];
        final overlap = await usecase(placeId: 'p1', slots: overlapping);
        expect((overlap as Err<void>).failure, isA<ValidationFailure>());
        verifyNever(() => repo.replaceSlots(placeId: 'p1', slots: overlapping));

        const adjacent = [
          SlotDraft(
            id: 's0',
            startTime: Duration(hours: 18),
            startDayOffset: 0,
            durationMinutes: 180,
          ),
          SlotDraft(
            id: 's1',
            startTime: Duration(hours: 21),
            startDayOffset: 0,
            durationMinutes: 180,
          ),
        ];
        when(
          () => repo.replaceSlots(placeId: 'p1', slots: adjacent),
        ).thenAnswer((_) async => const Ok<void>(null));

        expect(await usecase(placeId: 'p1', slots: adjacent), isA<Ok<void>>());
        verify(
          () => repo.replaceSlots(placeId: 'p1', slots: adjacent),
        ).called(1);
        verify(() => sync()).called(1);
      },
    );

    test(
      'PLC-1..3 WatchPlaceAdminItems, UpdatePlace, DeletePlace, DeleteSlot, WatchPlaces',
      () async {
        final members = _MockMembers();
        const p1 = Place(id: 'p1', name: 'Market');
        const slot = Slot(
          id: 's0',
          placeId: 'p1',
          position: 0,
          startTime: Duration(hours: 5),
          startDayOffset: 1,
          durationMinutes: 120,
        );
        const coord = AppUser(
          id: 'u1',
          name: 'Coord',
          phone: '1',
          isGeneralAdmin: false,
          hasSmartphone: true,
          isActive: true,
        );

        when(() => repo.watchPlaces()).thenAnswer((_) => Stream.value([p1]));
        when(
          () => repo.watchAllSlots(),
        ).thenAnswer((_) => Stream.value(const [slot]));
        when(
          () => repo.watchSlots('p1'),
        ).thenAnswer((_) => Stream.value(const [slot]));
        when(
          () => members.watchUsers(),
        ).thenAnswer((_) => Stream.value(const [coord]));
        when(() => members.watchMemberships()).thenAnswer(
          (_) => Stream.value(const [
            Membership(
              id: 'm1',
              placeId: 'p1',
              userId: 'u1',
              isCoordinator: true,
              isGuard: false,
            ),
          ]),
        );

        final schedule = _MockSchedule();
        when(
          () => schedule.watchShifts(),
        ).thenAnswer((_) => Stream.value(const []));

        final adminItems = await WatchPlaceAdminItems(
          repo,
          members,
          schedule,
          NightViewBuilder(
            const CoverageChecker(),
            TimezoneCommunityTime('Africa/Nairobi'),
          ),
          FakeClock(DateTime.utc(2026, 11, 25, 18)),
        )().first;
        expect(adminItems.single.slotCount, 1);
        expect(adminItems.single.coordinators, [coord]);
        expect(adminItems.single.props, [
          p1,
          1,
          [coord],
          0,
          0,
          false,
          null,
        ]);
        expect(await WatchPlaceSlots(repo)('p1').first, [slot]);
        expect(await WatchPlace(repo)('p1').first, p1);
        expect(await WatchPlaces(repo)().first, [p1]);

        final updatePlace = UpdatePlace(repo, sync);
        expect(
          (await updatePlace(id: 'p1', name: ' ') as Err<void>).failure,
          isA<ValidationFailure>(),
        );
        when(
          () => repo.updatePlace(id: 'p1', name: 'north'),
        ).thenAnswer((_) async => const Ok<void>(null));
        expect(await updatePlace(id: 'p1', name: ' North '), isA<Ok<void>>());

        when(
          () => repo.deletePlace('p1'),
        ).thenAnswer((_) async => const Ok<void>(null));
        expect(await DeletePlace(repo, sync)('p1'), isA<Ok<void>>());

        when(
          () => repo.deleteSlot('s0'),
        ).thenAnswer((_) async => const Ok<void>(null));
        expect(await DeleteSlot(repo, sync)('s0'), isA<Ok<void>>());

        when(
          () => repo.reorderSlots('p1', const ['s1', 's0']),
        ).thenAnswer((_) async => const Ok<void>(null));
        expect(
          await ReorderSlots(repo, sync)('p1', const ['s1', 's0']),
          isA<Ok<void>>(),
        );
        verify(() => repo.reorderSlots('p1', const ['s1', 's0'])).called(1);
      },
    );
  });
}
