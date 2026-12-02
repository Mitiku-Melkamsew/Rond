import 'package:flutter_test/flutter_test.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/places/domain/entities/place.dart';
import 'package:rond/features/places/domain/entities/slot.dart';
import 'package:rond/features/schedule/domain/entities/rotation_generator.dart';
import 'package:rond/features/schedule/domain/entities/rotation_guard.dart';
import 'package:timezone/data/latest.dart' as tzdata;

void main() {
  setUpAll(tzdata.initializeTimeZones);

  late TimezoneCommunityTime time;
  late RotationGenerator generator;

  setUp(() {
    time = TimezoneCommunityTime('Africa/Nairobi');
    generator = RotationGenerator(time);
  });

  Place makePlace() => const Place(id: 'p1', name: 'Market');

  DateTime nightOf(DateTime start) {
    final l = time.toLocal(start.subtract(const Duration(hours: 12)));
    return DateTime.utc(l.year, l.month, l.day);
  }

  final slots3 = [
    const Slot(
      id: 's0',
      placeId: 'p1',
      position: 0,
      startTime: Duration(hours: 3),
      startDayOffset: 1,
      durationMinutes: 120,
    ),
    const Slot(
      id: 's1',
      placeId: 'p1',
      position: 1,
      startTime: Duration(hours: 5),
      startDayOffset: 1,
      durationMinutes: 120,
    ),
    const Slot(
      id: 's2',
      placeId: 'p1',
      position: 2,
      startTime: Duration(hours: 7),
      startDayOffset: 1,
      durationMinutes: 120,
    ),
  ];

  group('RotationGenerator', () {
    test(
      'BR-1 / ROT-1 matches the SRS section 3.6 rotation table for 3 guards and 3 slots',
      () {
        final anchor = DateTime.utc(2026, 11, 1);
        final guards = [
          const RotationGuard(userId: 'A', rotationOrder: 0),
          const RotationGuard(userId: 'B', rotationOrder: 1),
          const RotationGuard(userId: 'C', rotationOrder: 2),
        ];

        final out = generator.generate(
          place: makePlace(),
          slots: slots3,
          guards: guards,
          fromNight: anchor,
          nights: 3,
          existing: const {},
          lastSlotIndexByGuard: const {},
        );

        expect(out, hasLength(9));
        List<String> onNight(int day, String slotId) => out
            .firstWhere(
              (g) =>
                  nightOf(g.start) == DateTime.utc(2026, 11, 1 + day) &&
                  g.slotId == slotId,
            )
            .guardIds;

        // Night 0: A->03:00, B->05:00, C->07:00
        expect(onNight(0, 's0'), ['A']);
        expect(onNight(0, 's1'), ['B']);
        expect(onNight(0, 's2'), ['C']);
        // Night 1: C->03:00, A->05:00, B->07:00
        expect(onNight(1, 's0'), ['C']);
        expect(onNight(1, 's1'), ['A']);
        expect(onNight(1, 's2'), ['B']);
        // Night 2: B->03:00, C->05:00, A->07:00
        expect(onNight(2, 's0'), ['B']);
        expect(onNight(2, 's1'), ['C']);
        expect(onNight(2, 's2'), ['A']);
      },
    );

    test(
      'BR-1 pairs guards round-robin across slots and leaves extra slots empty when understaffed',
      () {
        final anchor = DateTime.utc(2026, 11, 1);
        final outPaired = generator.generate(
          place: makePlace(),
          slots: slots3,
          guards: const [
            RotationGuard(userId: 'A', rotationOrder: 0),
            RotationGuard(userId: 'B', rotationOrder: 1),
            RotationGuard(userId: 'C', rotationOrder: 2),
            RotationGuard(userId: 'D', rotationOrder: 3),
          ],
          fromNight: anchor,
          nights: 1,
          existing: const {},
          lastSlotIndexByGuard: const {},
        );

        expect(outPaired.firstWhere((g) => g.slotId == 's0').guardIds, [
          'A',
          'D',
        ]);
        expect(outPaired.firstWhere((g) => g.slotId == 's1').guardIds, ['B']);
        expect(outPaired.firstWhere((g) => g.slotId == 's2').guardIds, ['C']);

        final outSparse = generator.generate(
          place: makePlace(),
          slots: slots3,
          guards: const [
            RotationGuard(userId: 'A', rotationOrder: 0),
            RotationGuard(userId: 'B', rotationOrder: 1),
          ],
          fromNight: anchor,
          nights: 1,
          existing: const {},
          lastSlotIndexByGuard: const {},
        );
        expect(outSparse.firstWhere((g) => g.slotId == 's2').guardIds, isEmpty);
      },
    );

    test(
      'BR-1b continues from previous slots when a guard leaves and assigns newcomers to least-loaded slot',
      () {
        final night = DateTime.utc(2026, 11, 10);
        // Scenario 13: Sara (was 0) dropped out; Daniel (was 1) & Hana (was 2) remain; Dawit joins.
        final guards = [
          const RotationGuard(userId: 'Daniel', rotationOrder: 1),
          const RotationGuard(userId: 'Hana', rotationOrder: 2),
          const RotationGuard(userId: 'Dawit', rotationOrder: 3),
        ];

        final out = generator.generate(
          place: makePlace(),
          slots: slots3,
          guards: guards,
          fromNight: night,
          nights: 1,
          existing: const {},
          lastSlotIndexByGuard: const {'Daniel': 1, 'Hana': 2},
        );

        // Daniel moves 1 -> 2, Hana moves 2 -> 0, slot 1 has 0 guards so Dawit takes slot 1.
        expect(out.firstWhere((g) => g.slotId == 's0').guardIds, ['Hana']);
        expect(out.firstWhere((g) => g.slotId == 's1').guardIds, ['Dawit']);
        expect(out.firstWhere((g) => g.slotId == 's2').guardIds, ['Daniel']);
      },
    );

    test(
      'BR-2 keeps fixed guards in their fixed slot every night without taking rotation slots',
      () {
        final anchor = DateTime.utc(2026, 11, 1);
        final guards = [
          const RotationGuard(userId: 'F', fixedSlotId: 's0'),
          const RotationGuard(userId: 'A', rotationOrder: 0),
          const RotationGuard(userId: 'B', rotationOrder: 1),
        ];

        final out = generator.generate(
          place: makePlace(),
          slots: slots3,
          guards: guards,
          fromNight: anchor,
          nights: 2,
          existing: const {},
          lastSlotIndexByGuard: const {},
        );

        expect(
          out
              .firstWhere((g) => nightOf(g.start) == anchor && g.slotId == 's0')
              .guardIds,
          ['A', 'F'],
        );
        expect(
          out
              .firstWhere(
                (g) =>
                    nightOf(g.start) == DateTime.utc(2026, 11, 2) &&
                    g.slotId == 's0',
              )
              .guardIds,
          ['F'],
        );
        expect(
          out
              .firstWhere(
                (g) =>
                    nightOf(g.start) == DateTime.utc(2026, 11, 2) &&
                    g.slotId == 's1',
              )
              .guardIds,
          ['A'],
        );
      },
    );

    test(
      'BR-3 / ROT-2 skips (slot, night) pairs that already exist (manual shifts)',
      () {
        final anchor = DateTime.utc(2026, 11, 1);
        final guards = [const RotationGuard(userId: 'A', rotationOrder: 0)];

        final out = generator.generate(
          place: makePlace(),
          slots: slots3,
          guards: guards,
          fromNight: anchor,
          nights: 2,
          existing: {SlotNight('s0', anchor)},
          lastSlotIndexByGuard: const {},
        );

        expect(
          out.where((g) => nightOf(g.start) == anchor && g.slotId == 's0'),
          isEmpty,
        );
        expect(out, hasLength(5));
      },
    );

    test(
      'BR-1b newcomer fills an empty slot before doubling up on a slot covered by a fixed guard',
      () {
        final night = DateTime.utc(2026, 11, 10);
        final guards = [
          const RotationGuard(userId: 'Fixed', fixedSlotId: 's0'),
          const RotationGuard(userId: 'A', rotationOrder: 0),
          const RotationGuard(userId: 'Newcomer', rotationOrder: 1),
        ];

        final out = generator.generate(
          place: makePlace(),
          slots: slots3,
          guards: guards,
          fromNight: night,
          nights: 1,
          existing: const {},
          // A was at s1 -> moves to s2; s0 already has Fixed; s1 is empty -> Newcomer takes s1!
          lastSlotIndexByGuard: const {'A': 1},
        );

        expect(out.firstWhere((g) => g.slotId == 's0').guardIds, ['Fixed']);
        expect(out.firstWhere((g) => g.slotId == 's1').guardIds, ['Newcomer']);
        expect(out.firstWhere((g) => g.slotId == 's2').guardIds, ['A']);
      },
    );

    test(
      'ROT-1 respects initialSlotIndexByGuard for Night 1 lineup and advances one slot per night',
      () {
        final guards = [
          const RotationGuard(userId: 'A', rotationOrder: 0),
          const RotationGuard(userId: 'B', rotationOrder: 1),
          const RotationGuard(userId: 'C', rotationOrder: 2),
        ];

        final out = generator.generate(
          place: makePlace(),
          slots: slots3,
          guards: guards,
          fromNight: DateTime.utc(2026, 11, 5),
          nights: 3,
          existing: const {},
          lastSlotIndexByGuard: const {},
          initialSlotIndexByGuard: const {'C': 0, 'A': 1, 'B': 2},
        );

        List<String> onNight(int day, String slotId) => out
            .firstWhere(
              (g) =>
                  nightOf(g.start) == DateTime.utc(2026, 11, 5 + day) &&
                  g.slotId == slotId,
            )
            .guardIds;

        expect(onNight(0, 's0'), ['C']);
        expect(onNight(0, 's1'), ['A']);
        expect(onNight(0, 's2'), ['B']);
        expect(onNight(1, 's0'), ['B']);
        expect(onNight(1, 's1'), ['C']);
        expect(onNight(1, 's2'), ['A']);
        expect(onNight(2, 's0'), ['A']);
        expect(onNight(2, 's1'), ['B']);
        expect(onNight(2, 's2'), ['C']);
      },
    );
  });
}
