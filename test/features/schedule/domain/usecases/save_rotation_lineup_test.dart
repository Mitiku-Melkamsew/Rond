import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/members/domain/entities/member_item.dart';
import 'package:rond/features/members/domain/entities/membership.dart';
import 'package:rond/features/members/domain/usecases/update_membership.dart';
import 'package:rond/features/places/domain/entities/slot.dart';
import 'package:rond/features/schedule/domain/entities/night_view.dart';
import 'package:rond/features/schedule/domain/entities/rotation_lineup_planner.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:rond/features/schedule/domain/entities/time_range.dart';
import 'package:rond/features/schedule/domain/usecases/save_rotation_lineup.dart';
import 'package:timezone/data/latest.dart' as tzdata;

class _MockUpdateMembership extends Mock implements UpdateMembership {}

void main() {
  setUpAll(() {
    tzdata.initializeTimeZones();
    registerFallbackValue(
      const Membership(
        id: 'm',
        placeId: 'p1',
        userId: 'u',
        isCoordinator: false,
        isGuard: true,
      ),
    );
  });

  const s0 = Slot(
    id: 's0',
    placeId: 'p1',
    position: 0,
    startTime: Duration(hours: 18),
    startDayOffset: 0,
    durationMinutes: 180,
  );
  const s1 = Slot(
    id: 's1',
    placeId: 'p1',
    position: 1,
    startTime: Duration(hours: 21),
    startDayOffset: 0,
    durationMinutes: 180,
  );
  const u1 = AppUser(
    id: 'u1',
    firstName: 'adane',
    lastName: 'kebede',
    name: 'adane kebede',
    phone: '1',
    isGeneralAdmin: false,
    hasSmartphone: true,
    isActive: true,
  );
  const u2 = AppUser(
    id: 'u2',
    firstName: 'bahiru',
    lastName: 'tadesse',
    name: 'bahiru tadesse',
    phone: '2',
    isGeneralAdmin: false,
    hasSmartphone: true,
    isActive: true,
  );
  const u3 = AppUser(
    id: 'u3',
    firstName: 'sara',
    lastName: 'bekele',
    name: 'sara bekele',
    phone: '3',
    isGeneralAdmin: false,
    hasSmartphone: true,
    isActive: true,
  );

  group('RotationLineupPlanner', () {
    test(
      'ROT-1 seeds fixed slots, tonight shifts, chronological order, completeness, and preview names',
      () {
        final time = TimezoneCommunityTime('Africa/Nairobi');
        final nights = NightViewBuilder(const CoverageChecker(), time);
        final now = DateTime.utc(2026, 11, 26, 10); // EAT 13:00 -> Nov 26
        final tonight = DateTime.utc(2026, 11, 26);

        const g1 = MemberItem(
          Membership(
            id: 'm1',
            placeId: 'p1',
            userId: 'u1',
            isCoordinator: false,
            isGuard: true,
            fixedSlotId: 's0',
          ),
          u1,
          s0,
        );
        const g2 = MemberItem(
          Membership(
            id: 'm2',
            placeId: 'p1',
            userId: 'u2',
            isCoordinator: false,
            isGuard: true,
            rotationOrder: 0,
          ),
          u2,
          null,
        );
        const g3 = MemberItem(
          Membership(
            id: 'm3',
            placeId: 'p1',
            userId: 'u3',
            isCoordinator: false,
            isGuard: true,
            rotationOrder: 1,
          ),
          u3,
          null,
        );

        expect(RotationLineupPlanner.isChronological([s1, s0]), isFalse);
        expect(RotationLineupPlanner.isChronological([s0, s1]), isTrue);

        final shift = Shift(
          id: 'sh1',
          placeId: 'p1',
          slotId: 's1',
          start: time.instantFor(
            nightDate: tonight,
            timeOfDay: const Duration(hours: 21),
            dayOffset: 0,
          ),
          end: time.instantFor(
            nightDate: DateTime.utc(2026, 11, 27),
            timeOfDay: const Duration(hours: 0),
            dayOffset: 0,
          ),
          source: ShiftSource.generated,
          guardIds: const ['u2'],
        );

        final seeded = RotationLineupPlanner.seedInitialLineup(
          sortedSlots: const [s0, s1],
          activeGuards: const [g1, g2, g3],
          shifts: [shift],
          nights: nights,
          now: now,
        );
        expect(seeded.fixedUsers, {'u1'});
        expect(seeded.slotByUser['u1'], 's0');
        expect(seeded.slotByUser['u2'], 's1');
        expect(
          RotationLineupPlanner.previewNamesForSlot(
            slots: const [s0, s1],
            activeGuards: const [g1, g2, g3],
            slotByUser: {'u1': 's0', 'u2': 's1'},
            fixedUsers: const {'u1'},
            nightOffset: 0,
            slotIdx: 0,
          ),
          ['Adane Kebede (Fixed)'],
        );
        expect(
          RotationLineupPlanner.previewNamesForSlot(
            slots: const [s0, s1],
            activeGuards: const [g1, g2, g3],
            slotByUser: {'u1': 's0', 'u2': 's1'},
            fixedUsers: const {'u1'},
            nightOffset: 1,
            slotIdx: 0,
          ),
          ['Adane Kebede (Fixed)'],
        );
        expect(
          RotationLineupPlanner.previewNamesForSlot(
            slots: const [s0, s1],
            activeGuards: const [g1, g2, g3],
            slotByUser: {'u1': 's0', 'u2': 's1'},
            fixedUsers: const {'u1'},
            nightOffset: 1,
            slotIdx: 1,
          ),
          ['Bahiru Tadesse'],
        );
        expect(
          RotationLineupPlanner.initialSlotIndexByGuard(
            slots: const [s0, s1],
            slotByUser: {'u1': 's0', 'u2': 's1'},
            fixedUsers: const {'u1'},
          ),
          {'u2': 1},
        );
      },
    );
  });

  group('SaveRotationLineup', () {
    test(
      'ROT-2 persists fixed/rotating swaps and stops on first error',
      () async {
        final upd = _MockUpdateMembership();
        when(() => upd(any())).thenAnswer((_) async => const Ok<void>(null));

        const g1 = MemberItem(
          Membership(
            id: 'm1',
            placeId: 'p1',
            userId: 'u1',
            isCoordinator: false,
            isGuard: true,
            rotationOrder: 0,
          ),
          u1,
          null,
        );
        const g2 = MemberItem(
          Membership(
            id: 'm2',
            placeId: 'p1',
            userId: 'u2',
            isCoordinator: false,
            isGuard: true,
            fixedSlotId: 's0',
          ),
          u2,
          s0,
        );
        const g3 = MemberItem(
          Membership(
            id: 'm3',
            placeId: 'p1',
            userId: 'u3',
            isCoordinator: false,
            isGuard: true,
            rotationOrder: 1,
          ),
          u3,
          null,
        );

        final uc = SaveRotationLineup(upd);
        final res = await uc(
          slots: const [s0, s1],
          activeGuards: const [g1, g2, g3],
          // u1 becomes fixed on s0, u2 switches to rotating on s1, u3 left unassigned
          slotByUser: const {'u1': 's0', 'u2': 's1'},
          fixedUsers: const {'u1'},
        );
        expect((res as Ok<Map<String, int>>).value, {'u2': 1});
        verify(() => upd(any())).called(greaterThanOrEqualTo(3));

        // Second pass returns failure cleanly if phase 1 fails.
        when(
          () => upd(any()),
        ).thenAnswer((_) async => const Err<void>(OfflineFailure()));
        final err1 = await uc(
          slots: const [s0, s1],
          activeGuards: const [g1],
          slotByUser: const {'u1': 's0'},
          fixedUsers: const {'u1'},
        );
        expect((err1 as Err<Map<String, int>>).failure, isA<OfflineFailure>());

        // Empty guards short-circuits cleanly.
        expect(
          await uc(
            slots: const [s0, s1],
            activeGuards: const [],
            slotByUser: const {},
            fixedUsers: const {},
          ),
          isA<Ok<Map<String, int>>>(),
        );
      },
    );
  });
}
