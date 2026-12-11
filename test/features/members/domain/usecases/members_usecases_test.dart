import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/members/domain/entities/membership.dart';
import 'package:rond/features/members/domain/repositories/members_repository.dart';
import 'package:rond/features/members/domain/usecases/add_members.dart';
import 'package:rond/features/members/domain/usecases/count_upcoming_shifts.dart';
import 'package:rond/features/members/domain/usecases/create_user.dart';
import 'package:rond/features/members/domain/usecases/move_member.dart';
import 'package:rond/features/members/domain/usecases/remove_member.dart';
import 'package:rond/features/members/domain/usecases/reset_password.dart';
import 'package:rond/features/members/domain/usecases/set_user_active.dart';
import 'package:rond/features/members/domain/usecases/update_membership.dart';
import 'package:rond/features/members/domain/usecases/update_user.dart';
import 'package:rond/features/members/domain/usecases/watch_addable_users.dart';
import 'package:rond/features/members/domain/usecases/watch_members.dart';
import 'package:rond/features/members/domain/usecases/watch_user_admin_items.dart';
import 'package:rond/features/places/domain/entities/place.dart';
import 'package:rond/features/places/domain/entities/slot.dart';
import 'package:rond/features/places/domain/repositories/places_repository.dart';
import 'package:rond/features/schedule/domain/repositories/schedule_repository.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:rond/features/sync/domain/usecases/sync_snapshot.dart';

import '../../../../helpers/fake_clock.dart';

class _MockMembers extends Mock implements MembersRepository {}

class _MockPlaces extends Mock implements PlacesRepository {}

class _MockSchedule extends Mock implements ScheduleRepository {}

class _MockSync extends Mock implements SyncSnapshot {}

void main() {
  late _MockMembers members;
  late _MockSchedule schedule;
  late _MockSync sync;

  setUp(() {
    members = _MockMembers();
    schedule = _MockSchedule();
    sync = _MockSync();
    when(() => sync()).thenAnswer((_) async => Ok(DateTime.utc(2026, 11, 25)));
  });

  test(
    'USR-1, AUTH-5 CreateUser splits first/last name, predicts password, normalizes lowercase, skips password for basic-phone guards, and resyncs',
    () async {
      final usecase = CreateUser(members, sync);

      expect(
        (await usecase(
                  firstName: '',
                  lastName: 'Kebede',
                  phone: '0911000001',
                  hasSmartphone: false,
                )
                as Err<String>)
            .failure,
        isA<ValidationFailure>(),
      );
      expect(
        (await usecase(
                  firstName: 'Bob',
                  lastName: 'Alemu',
                  phone: '123',
                  hasSmartphone: false,
                )
                as Err<String>)
            .failure,
        isA<ValidationFailure>(),
      );
      expect(
        (await usecase(
                  firstName: 'Bob',
                  lastName: 'Alemu',
                  phone: '0911000001',
                  hasSmartphone: true,
                  password: '123',
                )
                as Err<String>)
            .failure,
        isA<ValidationFailure>(),
      );

      when(
        () => members.createUser(
          firstName: 'basic',
          lastName: 'guard',
          phone: '0911000011',
          hasSmartphone: false,
          password: null,
          isGeneralAdmin: false,
        ),
      ).thenAnswer((_) async => const Ok<void>(null));

      final ok = await usecase(
        firstName: ' Basic ',
        lastName: ' GUARD ',
        phone: '0911-000-011',
        hasSmartphone: false,
      );
      expect((ok as Ok<String>).value, '');
      verify(() => sync()).called(1);

      when(
        () => members.createUser(
          firstName: 'adane',
          lastName: 'kebede',
          phone: '0911223344',
          hasSmartphone: true,
          password: 'adane3344',
          isGeneralAdmin: true,
        ),
      ).thenAnswer((_) async => const Ok<void>(null));

      final smartOk = await usecase(
        firstName: 'Adane',
        lastName: 'Kebede',
        phone: '0911-22-3344',
        hasSmartphone: true,
        isGeneralAdmin: true,
      );
      expect((smartOk as Ok<String>).value, 'adane3344');
    },
  );

  test(
    'MEM-2 UpdateMembership blocks rotation/fixed fields when not a guard',
    () async {
      final usecase = UpdateMembership(members, sync);
      const bad = Membership(
        id: 'm1',
        placeId: 'p1',
        userId: 'u1',
        isCoordinator: true,
        isGuard: false,
        rotationOrder: 0,
      );
      expect(
        (await usecase(bad) as Err<void>).failure,
        isA<ValidationFailure>(),
      );
    },
  );

  test(
    'MEM-1 MoveMember swaps adjacent rotating guards and CountUpcomingShifts filters by end > now',
    () async {
      const m0 = Membership(
        id: 'm0',
        placeId: 'p1',
        userId: 'u0',
        isCoordinator: false,
        isGuard: true,
        rotationOrder: 0,
      );
      const m1 = Membership(
        id: 'm1',
        placeId: 'p1',
        userId: 'u1',
        isCoordinator: false,
        isGuard: true,
        rotationOrder: 1,
      );
      when(
        () => members.watchMemberships(),
      ).thenAnswer((_) => Stream.value(const [m0, m1]));
      when(
        () => members.swapRotationOrder(m1, m0),
      ).thenAnswer((_) async => const Ok<void>(null));

      final res = await MoveMember(members, sync)(
        placeId: 'p1',
        membershipId: 'm1',
        delta: -1,
      );
      expect(res, isA<Ok<void>>());
      verify(() => members.swapRotationOrder(m1, m0)).called(1);

      final clock = FakeClock(DateTime.utc(2026, 11, 25, 10));
      when(() => schedule.watchShifts()).thenAnswer(
        (_) => Stream.value([
          Shift(
            id: 'past',
            placeId: 'p1',
            start: clock.now().subtract(const Duration(hours: 3)),
            end: clock.now().subtract(const Duration(hours: 1)),
            source: ShiftSource.generated,
            guardIds: const ['u1'],
          ),
          Shift(
            id: 'fut',
            placeId: 'p1',
            start: clock.now().add(const Duration(hours: 1)),
            end: clock.now().add(const Duration(hours: 3)),
            source: ShiftSource.generated,
            guardIds: const ['u1'],
          ),
        ]),
      );

      expect(
        await CountUpcomingShifts(schedule, clock)('u1', placeId: 'p1'),
        1,
      );
    },
  );

  test(
    'MEM-1..3 WatchMembers sorts rotating, fixed, and coordinator-only; AddMembers & RemoveMember resync',
    () async {
      final places = _MockPlaces();
      const uRot = AppUser(
        id: 'u1',
        name: 'Rot',
        phone: '1',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const uFix = AppUser(
        id: 'u2',
        name: 'Fix',
        phone: '2',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const uCoord = AppUser(
        id: 'u3',
        name: 'Coord',
        phone: '3',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const uFree = AppUser(
        id: 'u4',
        name: 'Free',
        phone: '4',
        isGeneralAdmin: false,
        hasSmartphone: false,
        isActive: true,
      );
      const slot0 = Slot(
        id: 's0',
        placeId: 'p1',
        position: 0,
        startTime: Duration(hours: 5),
        startDayOffset: 1,
        durationMinutes: 120,
      );

      const ms = [
        Membership(
          id: 'mc',
          placeId: 'p1',
          userId: 'u3',
          isCoordinator: true,
          isGuard: false,
        ),
        Membership(
          id: 'mf',
          placeId: 'p1',
          userId: 'u2',
          isCoordinator: false,
          isGuard: true,
          fixedSlotId: 's0',
        ),
        Membership(
          id: 'mr',
          placeId: 'p1',
          userId: 'u1',
          isCoordinator: false,
          isGuard: true,
          rotationOrder: 0,
        ),
      ];

      when(
        () => members.watchMemberships(),
      ).thenAnswer((_) => Stream.value(ms));
      when(
        () => members.watchUsers(),
      ).thenAnswer((_) => Stream.value(const [uRot, uFix, uCoord, uFree]));
      when(
        () => places.watchSlots('p1'),
      ).thenAnswer((_) => Stream.value(const [slot0]));

      final mData = await WatchMembers(members, places)('p1').first;
      expect(mData.items.map((i) => i.user.id), ['u1', 'u2', 'u3']);
      expect(mData.items[1].fixedSlot, slot0);
      expect(mData.props, [
        mData.items,
        const [slot0],
      ]);
      expect(mData.items.first.props, [ms[2], uRot, null]);

      final addable = await WatchAddableUsers(members)('p1').first;
      expect(addable, [uFree]);

      final addMembers = AddMembers(members, sync);
      expect(
        (await addMembers(
                  placeId: 'p1',
                  userIds: const [],
                  asGuard: true,
                  asCoordinator: false,
                )
                as Err<void>)
            .failure,
        isA<ValidationFailure>(),
      );
      when(
        () => members.addMember(
          placeId: 'p1',
          userId: 'u4',
          isGuard: true,
          isCoordinator: false,
          rotationOrder: 1,
        ),
      ).thenAnswer((_) async => const Ok<void>(null));
      expect(
        await addMembers(
          placeId: 'p1',
          userIds: const ['u4'],
          asGuard: true,
          asCoordinator: false,
        ),
        isA<Ok<void>>(),
      );

      when(
        () => members.removeMember('mc'),
      ).thenAnswer((_) async => const Ok<void>(null));
      expect(await RemoveMember(members, sync)('mc'), isA<Ok<void>>());

      when(
        () => members.updateMembership(
          id: 'mc',
          isGuard: false,
          isCoordinator: true,
          rotationOrder: null,
          fixedSlotId: null,
        ),
      ).thenAnswer((_) async => const Ok<void>(null));
      expect(await UpdateMembership(members, sync)(ms[0]), isA<Ok<void>>());
    },
  );

  test(
    'USR-1, AUTH-4 WatchUserAdminItems, ResetPassword, and SetUserActive',
    () async {
      final clock = FakeClock(DateTime.utc(2026, 11, 25, 10));
      const u1 = AppUser(
        id: 'u1',
        name: 'Dan',
        phone: '1',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      when(
        () => members.watchUsers(),
      ).thenAnswer((_) => Stream.value(const [u1]));
      when(() => schedule.watchShifts()).thenAnswer(
        (_) => Stream.value([
          Shift(
            id: 'sh1',
            placeId: 'p1',
            start: clock.now().add(const Duration(hours: 1)),
            end: clock.now().add(const Duration(hours: 3)),
            source: ShiftSource.generated,
            guardIds: const ['u1'],
          ),
        ]),
      );

      final places = _MockPlaces();
      when(() => members.watchMemberships()).thenAnswer(
        (_) => Stream.value(const [
          Membership(
            id: 'm1',
            placeId: 'p1',
            userId: 'u1',
            isCoordinator: false,
            isGuard: true,
          ),
        ]),
      );
      when(() => places.watchPlaces()).thenAnswer(
        (_) => Stream.value(const [Place(id: 'p1', name: 'mesmer')]),
      );
      final adminItems = await WatchUserAdminItems(
        members,
        schedule,
        clock,
        places,
      )().first;
      expect(adminItems.single.upcomingShifts, 1);
      expect(adminItems.single.placeNames, ['Mesmer']);
      expect(adminItems.single.props, [
        u1,
        1,
        ['Mesmer'],
      ]);

      final reset = ResetPassword(members);
      expect(
        (await reset(userId: 'u1', password: '123') as Err<void>).failure,
        isA<ValidationFailure>(),
      );
      when(
        () => members.resetPassword(userId: 'u1', password: 'newpass'),
      ).thenAnswer((_) async => const Ok<void>(null));
      expect(await reset(userId: 'u1', password: 'newpass'), isA<Ok<void>>());

      when(
        () => members.setUserActive(userId: 'u1', active: false),
      ).thenAnswer((_) async => const Ok<void>(null));
      expect(
        await SetUserActive(members, sync)(userId: 'u1', active: false),
        isA<Ok<void>>(),
      );

      when(
        () => members.updateUser(
          userId: 'u1',
          firstName: 'dan',
          lastName: 'tesfaye',
          phone: '0911000099',
          hasSmartphone: true,
          isGeneralAdmin: false,
          isActive: true,
        ),
      ).thenAnswer((_) async => const Ok<void>(null));
      final upd = UpdateUser(members, sync);
      expect(
        (await upd(
                  userId: 'u1',
                  firstName: '',
                  lastName: 'Tesfaye',
                  phone: '0911000099',
                  hasSmartphone: true,
                  isGeneralAdmin: false,
                  isActive: true,
                )
                as Err<void>)
            .failure,
        isA<ValidationFailure>(),
      );
      expect(
        (await upd(
                  userId: 'u1',
                  firstName: 'Dan',
                  lastName: '',
                  phone: '0911000099',
                  hasSmartphone: true,
                  isGeneralAdmin: false,
                  isActive: true,
                )
                as Err<void>)
            .failure,
        isA<ValidationFailure>(),
      );
      expect(
        (await upd(
                  userId: 'u1',
                  firstName: 'Dan',
                  lastName: 'Tesfaye',
                  phone: '12',
                  hasSmartphone: true,
                  isGeneralAdmin: false,
                  isActive: true,
                )
                as Err<void>)
            .failure,
        isA<ValidationFailure>(),
      );
      expect(
        (await upd(
                  userId: 'u1',
                  firstName: 'Dan',
                  lastName: 'Tesfaye',
                  phone: '0911000099',
                  hasSmartphone: false,
                  isGeneralAdmin: true,
                  isActive: true,
                )
                as Err<void>)
            .failure,
        isA<ValidationFailure>(),
      );
      expect(
        await upd(
          userId: 'u1',
          firstName: ' Dan ',
          lastName: ' TESFAYE ',
          phone: '0911-000-099',
          hasSmartphone: true,
          isGeneralAdmin: false,
          isActive: true,
        ),
        isA<Ok<void>>(),
      );
    },
  );

  test(
    'AUD-08 AddMembers syncs partial progress before returning Err on mid-loop failure',
    () async {
      when(
        () => members.watchMemberships(),
      ).thenAnswer((_) => Stream.value(const []));
      when(
        () => members.addMember(
          placeId: 'p1',
          userId: 'u1',
          isGuard: true,
          isCoordinator: false,
          rotationOrder: 0,
        ),
      ).thenAnswer((_) async => const Ok<void>(null));
      when(
        () => members.addMember(
          placeId: 'p1',
          userId: 'u2',
          isGuard: true,
          isCoordinator: false,
          rotationOrder: 1,
        ),
      ).thenAnswer((_) async => const Err<void>(ServerFailure('boom')));

      final res = await AddMembers(members, sync)(
        placeId: 'p1',
        userIds: const ['u1', 'u2'],
        asGuard: true,
        asCoordinator: false,
      );

      expect(res, isA<Err<void>>());
      verify(() => sync()).called(1);
    },
  );
}
