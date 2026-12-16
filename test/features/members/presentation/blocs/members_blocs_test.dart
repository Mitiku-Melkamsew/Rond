import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/members/domain/entities/member_item.dart';
import 'package:rond/features/members/domain/entities/membership.dart';
import 'package:rond/features/members/domain/entities/user_admin_item.dart';
import 'package:rond/features/members/domain/usecases/add_members.dart';
import 'package:rond/features/members/domain/usecases/count_upcoming_shifts.dart';
import 'package:rond/features/members/domain/usecases/create_user.dart';
import 'package:rond/features/members/domain/usecases/move_member.dart';
import 'package:rond/features/members/domain/usecases/remove_member.dart';
import 'package:rond/features/members/domain/usecases/reset_password.dart';
import 'package:rond/features/members/domain/usecases/set_user_active.dart';
import 'package:rond/features/members/domain/usecases/set_user_availability.dart';
import 'package:rond/features/members/domain/usecases/update_membership.dart';
import 'package:rond/features/members/domain/usecases/update_user.dart';
import 'package:rond/features/members/domain/usecases/watch_addable_users.dart';
import 'package:rond/features/members/domain/usecases/watch_members.dart';
import 'package:rond/features/members/domain/usecases/watch_user_admin_items.dart';
import 'package:rond/features/members/presentation/blocs/add_member_bloc.dart';
import 'package:rond/features/members/presentation/blocs/add_member_event.dart';
import 'package:rond/features/members/presentation/blocs/admin_users_bloc.dart';
import 'package:rond/features/members/presentation/blocs/admin_users_event.dart';
import 'package:rond/features/members/presentation/blocs/members_bloc.dart';
import 'package:rond/features/members/presentation/blocs/members_event.dart';
import 'package:rond/features/members/presentation/blocs/members_state.dart';
import 'package:rond/features/members/presentation/blocs/user_form_bloc.dart';
import 'package:rond/features/members/presentation/blocs/user_form_event.dart';
import 'package:rond/features/places/domain/entities/slot.dart';

class _MockWatchMembers extends Mock implements WatchMembers {}

class _MockMoveMember extends Mock implements MoveMember {}

class _MockUpdateMembership extends Mock implements UpdateMembership {}

class _MockRemoveMember extends Mock implements RemoveMember {}

class _MockCountUpcomingShifts extends Mock implements CountUpcomingShifts {}

class _MockWatchAddableUsers extends Mock implements WatchAddableUsers {}

class _MockAddMembers extends Mock implements AddMembers {}

class _MockWatchUserAdminItems extends Mock implements WatchUserAdminItems {}

class _MockResetPassword extends Mock implements ResetPassword {}

class _MockSetUserActive extends Mock implements SetUserActive {}

class _MockSetUserAvailability extends Mock implements SetUserAvailability {}

class _MockCreateUser extends Mock implements CreateUser {}

class _MockUpdateUser extends Mock implements UpdateUser {}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const Membership(
        id: 'm',
        placeId: 'p1',
        userId: 'u1',
        isCoordinator: false,
        isGuard: true,
      ),
    );
  });

  const u1 = AppUser(
    id: 'u1',
    firstName: 'adane',
    lastName: 'kebede',
    name: 'adane kebede',
    phone: '0911000001',
    isGeneralAdmin: false,
    hasSmartphone: true,
    isActive: true,
  );
  const slot = Slot(
    id: 'sl0',
    placeId: 'p1',
    position: 0,
    startTime: Duration(hours: 18),
    startDayOffset: 0,
    durationMinutes: 180,
  );
  const memGuard = Membership(
    id: 'm1',
    placeId: 'p1',
    userId: 'u1',
    isCoordinator: false,
    isGuard: true,
    rotationOrder: 0,
  );
  const item = MemberItem(memGuard, u1, slot);

  group('MembersBloc & Events/States', () {
    late _MockWatchMembers watch;
    late _MockMoveMember move;
    late _MockUpdateMembership upd;
    late _MockRemoveMember remove;
    late _MockCountUpcomingShifts countShifts;

    setUp(() {
      watch = _MockWatchMembers();
      move = _MockMoveMember();
      upd = _MockUpdateMembership();
      remove = _MockRemoveMember();
      countShifts = _MockCountUpcomingShifts();

      when(
        () => watch('p1'),
      ).thenAnswer((_) => Stream.value(const MembersData([item], [slot])));
      when(
        () => move(
          placeId: any(named: 'placeId'),
          membershipId: any(named: 'membershipId'),
          delta: any(named: 'delta'),
        ),
      ).thenAnswer((_) async => const Ok<void>(null));
      when(() => upd(any())).thenAnswer((_) async => const Ok<void>(null));
      when(() => remove(any())).thenAnswer((_) async => const Ok<void>(null));
      when(() => countShifts('u1', placeId: 'p1')).thenAnswer((_) async => 3);
    });

    test('NFR-MNT-1 event and state props cover equatable contracts', () {
      const prompt = MemberRemovePrompt(item: item, upcomingShifts: 2);
      expect(prompt.props, [item, 2]);
      expect(const MembersStarted('p1').props, ['p1']);
      expect(const MemberMoved(membershipId: 'm1', delta: -1).props, [
        'm1',
        -1,
      ]);
      expect(
        const MemberFixedSlotChanged(membership: memGuard, slotId: 'sl0').props,
        [memGuard, 'sl0'],
      );
      expect(const MemberGuardToggled(memGuard).props, [memGuard]);
      expect(const MemberCoordinatorToggled(memGuard).props, [memGuard]);
      expect(const MemberRemovalRequested(item).props, [item]);
      expect(
        const MemberRemovalConfirmed(item: item, upcomingShifts: 2).props,
        [item, 2],
      );
      expect(const MembersData([item], [slot]).props, [
        [item],
        [slot],
      ]);
      expect(item.props, [memGuard, u1, slot]);
    });

    blocTest<MembersBloc, MembersState>(
      'handles move, fixed slot, role toggles, removal flow, and error feedback',
      build: () => MembersBloc(watch, move, upd, remove, countShifts),
      act: (b) async {
        b.add(const MembersStarted('p1'));
        await Future<void>.delayed(Duration.zero);
        b.add(const MemberMoved(membershipId: 'm1', delta: 1));
        b.add(
          const MemberFixedSlotChanged(membership: memGuard, slotId: 'sl0'),
        );
        b.add(const MemberFixedSlotChanged(membership: memGuard, slotId: ''));
        b.add(const MemberGuardToggled(memGuard));
        b.add(MemberGuardToggled(memGuard.copyWithValues(isGuard: false)));
        b.add(const MemberCoordinatorToggled(memGuard));
        b.add(const MemberRemovalRequested(item));
        await Future<void>.delayed(Duration.zero);
        b.add(const MemberRemovalConfirmed(item: item, upcomingShifts: 3));
        await Future<void>.delayed(Duration.zero);
        b.add(const MembersFeedbackCleared());

        when(
          () => upd(any()),
        ).thenAnswer((_) async => const Err<void>(OfflineFailure()));
        b.add(const MemberCoordinatorToggled(memGuard));
        await Future<void>.delayed(Duration.zero);
        when(
          () => remove('m1'),
        ).thenAnswer((_) async => const Err<void>(OfflineFailure()));
        b.add(const MemberRemovalConfirmed(item: item, upcomingShifts: 0));
      },
      verify: (b) {
        expect(b.state.error, isNotNull);
        verify(
          () => move(placeId: 'p1', membershipId: 'm1', delta: 1),
        ).called(1);
        verify(() => remove('m1')).called(2);
      },
    );

    test('availability changes surface affected upcoming guards', () async {
      final setAvailability = _MockSetUserAvailability();
      when(
        () => setAvailability(
          userId: 'u1',
          until: any(named: 'until'),
          reason: null,
        ),
      ).thenAnswer((_) async => const Ok<void>(null));
      final bloc = MembersBloc(
        watch,
        move,
        upd,
        remove,
        countShifts,
        setUserAvailability: setAvailability,
      )..add(const MembersStarted('p1'));
      await Future<void>.delayed(Duration.zero);

      bloc.add(
        MemberAvailabilityChanged(
          userId: 'u1',
          until: DateTime.utc(2026, 12, 18),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.affectedRows, hasLength(1));
      expect(bloc.state.affectedRows!.single.name, 'Adane Kebede');
      await bloc.close();
    });
  });

  group('AddMemberBloc, AdminUsersBloc & UserFormBloc', () {
    test(
      'MEM-1 AddMemberBloc covers query, selection, role toggles, and submit',
      () async {
        final watch = _MockWatchAddableUsers();
        final add = _MockAddMembers();
        when(() => watch('p1')).thenAnswer((_) => Stream.value(const [u1]));
        when(
          () => add(
            placeId: 'p1',
            userIds: const ['u1'],
            asGuard: false,
            asCoordinator: true,
          ),
        ).thenAnswer((_) async => const Ok<void>(null));

        expect(const AddMemberStarted('p1').props, ['p1']);
        expect(const AddMemberSearchChanged('a').props, ['a']);
        expect(const AddMemberUserToggled('u1').props, ['u1']);
        expect(const AddMemberGuardRoleToggled(true).props, [true]);
        expect(const AddMemberCoordinatorRoleToggled(true).props, [true]);
        expect(const AddMemberSubmitted(canAssignCoordinator: true).props, [
          true,
        ]);

        final bloc = AddMemberBloc(watch, add)
          ..add(const AddMemberStarted('p1'));
        await Future<void>.delayed(Duration.zero);
        bloc
          ..add(const AddMemberSearchChanged('adane'))
          ..add(const AddMemberUserToggled('u1'))
          ..add(const AddMemberUserToggled('u1'))
          ..add(const AddMemberUserToggled('u1'))
          ..add(const AddMemberGuardRoleToggled(false))
          ..add(const AddMemberCoordinatorRoleToggled(true))
          ..add(const AddMemberSubmitted(canAssignCoordinator: true));
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.done, isTrue);

        when(
          () => add(
            placeId: any(named: 'placeId'),
            userIds: any(named: 'userIds'),
            asGuard: any(named: 'asGuard'),
            asCoordinator: any(named: 'asCoordinator'),
          ),
        ).thenAnswer(
          (_) async => const Err<void>(ValidationFailure('pick one')),
        );
        bloc.add(const AddMemberSubmitted(canAssignCoordinator: true));
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.error, 'pick one');
        await bloc.close();
      },
    );

    test(
      'USR-1 AdminUsersBloc covers query, filter, reset password, active toggles, and affected rows',
      () async {
        final watch = _MockWatchUserAdminItems();
        final reset = _MockResetPassword();
        final setActive = _MockSetUserActive();
        final setAvailability = _MockSetUserAvailability();
        const adminItem = UserAdminItem(u1, 2);

        when(() => watch()).thenAnswer((_) => Stream.value(const [adminItem]));
        when(
          () => reset(userId: 'u1', password: 'secret'),
        ).thenAnswer((_) async => const Ok<void>(null));
        when(
          () => setActive(userId: 'u1', active: true),
        ).thenAnswer((_) async => const Ok<void>(null));
        when(
          () => setActive(userId: 'u1', active: false),
        ).thenAnswer((_) async => const Ok<void>(null));
        when(
          () => setAvailability(
            userId: 'u1',
            until: any(named: 'until'),
            reason: any(named: 'reason'),
          ),
        ).thenAnswer((_) async => const Ok<void>(null));

        expect(const AdminUsersQueryChanged('x').props, ['x']);
        expect(const AdminUsersFilterChanged(UserFilter.active).props, [
          UserFilter.active,
        ]);
        expect(
          const AdminUserPasswordReset(userId: 'u1', password: 'p').props,
          ['u1', 'p'],
        );
        expect(
          const AdminUserActiveUpdated(item: adminItem, active: true).props,
          [adminItem, true],
        );
        expect(
          const AdminUserAvailabilityUpdated(
            userId: 'u1',
            until: null,
            reason: null,
          ).props,
          ['u1', null, null],
        );

        final bloc = AdminUsersBloc(watch, reset, setActive, setAvailability)
          ..add(const AdminUsersStarted());
        await Future<void>.delayed(Duration.zero);

        bloc
          ..add(const AdminUsersQueryChanged('adane'))
          ..add(const AdminUsersFilterChanged(UserFilter.active));
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.filteredItems, [adminItem]);

        bloc.add(
          const AdminUserPasswordReset(userId: 'u1', password: 'secret'),
        );
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.feedback, 'Password changed');

        bloc.add(const AdminUserActiveUpdated(item: adminItem, active: true));
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.feedback, 'Adane Kebede account reactivated');

        bloc.add(const AdminUserActiveUpdated(item: adminItem, active: false));
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.affectedRows, hasLength(1));
        bloc.add(const AdminUsersFeedbackCleared());
        await Future<void>.delayed(Duration.zero);

        final unavailableUntil = DateTime.utc(2026, 12, 18);
        bloc.add(
          AdminUserAvailabilityUpdated(userId: 'u1', until: unavailableUntil),
        );
        await Future<void>.delayed(Duration.zero);
        verify(
          () => setAvailability(
            userId: 'u1',
            until: unavailableUntil,
            reason: null,
          ),
        ).called(1);
        expect(bloc.state.feedback, 'Adane Kebede marked unavailable');
        expect(bloc.state.affectedRows, hasLength(1));

        when(
          () => reset(userId: 'u1', password: 'bad'),
        ).thenAnswer((_) async => const Err<void>(ValidationFailure('short')));
        bloc.add(const AdminUserPasswordReset(userId: 'u1', password: 'bad'));
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.isError, isTrue);

        when(
          () => setActive(userId: 'u1', active: false),
        ).thenAnswer((_) async => const Err<void>(OfflineFailure()));
        bloc.add(const AdminUserActiveUpdated(item: adminItem, active: false));
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.isError, isTrue);

        bloc.add(const AdminUsersFeedbackCleared());
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.feedback, isNull);
        await bloc.close();
      },
    );

    test(
      'USR-1 UserFormBloc covers create/edit errors and equatable props',
      () async {
        final create = _MockCreateUser();
        final update = _MockUpdateUser();

        const createEv = UserCreateSubmitted(
          firstName: 'Hana',
          lastName: 'T',
          phone: '0911',
          hasSmartphone: true,
          password: 'pw',
          isGeneralAdmin: false,
        );
        const editEv = UserEditSubmitted(
          userId: 'u1',
          firstName: 'Hana',
          lastName: 'T',
          phone: '0911',
          hasSmartphone: true,
          isGeneralAdmin: false,
          isActive: true,
        );
        expect(createEv.props, ['Hana', 'T', '0911', true, 'pw', false, null]);
        expect(editEv.props, ['u1', 'Hana', 'T', '0911', true, false, true]);

        when(
          () => create(
            firstName: any(named: 'firstName'),
            lastName: any(named: 'lastName'),
            phone: any(named: 'phone'),
            hasSmartphone: any(named: 'hasSmartphone'),
            password: any(named: 'password'),
            isGeneralAdmin: any(named: 'isGeneralAdmin'),
          ),
        ).thenAnswer((_) async => const Err<String>(OfflineFailure()));
        when(
          () => update(
            userId: any(named: 'userId'),
            firstName: any(named: 'firstName'),
            lastName: any(named: 'lastName'),
            phone: any(named: 'phone'),
            hasSmartphone: any(named: 'hasSmartphone'),
            isGeneralAdmin: any(named: 'isGeneralAdmin'),
            isActive: any(named: 'isActive'),
          ),
        ).thenAnswer((_) async => const Err<void>(OfflineFailure()));

        final bloc = UserFormBloc(create, update)..add(createEv);
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.error, isNotNull);

        bloc.add(editEv);
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.error, isNotNull);
        await bloc.close();
      },
    );

    test('USR-1 can create a user directly into a selected place', () async {
      final create = _MockCreateUser();
      final update = _MockUpdateUser();
      final watchAddable = _MockWatchAddableUsers();
      final addMembers = _MockAddMembers();
      when(
        () => create(
          firstName: 'Hana',
          lastName: 'Tesfaye',
          phone: '0911000001',
          hasSmartphone: true,
          password: 'hana1234',
          isGeneralAdmin: false,
        ),
      ).thenAnswer((_) async => const Ok<String>('hana1234'));
      when(
        () => watchAddable('p1'),
      ).thenAnswer((_) => Stream.value(const [u1]));
      when(
        () => addMembers(
          placeId: 'p1',
          userIds: const ['u1'],
          asGuard: true,
          asCoordinator: false,
        ),
      ).thenAnswer((_) async => const Ok<void>(null));

      final bloc =
          UserFormBloc(
            create,
            update,
            watchAddableUsers: watchAddable,
            addMembers: addMembers,
          )..add(
            const UserCreateSubmitted(
              firstName: 'Hana',
              lastName: 'Tesfaye',
              phone: '0911000001',
              hasSmartphone: true,
              password: 'hana1234',
              isGeneralAdmin: false,
              placeId: 'p1',
            ),
          );
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.createdPassword, 'hana1234');
      expect(bloc.state.error, isNull);
      verify(
        () => addMembers(
          placeId: 'p1',
          userIds: const ['u1'],
          asGuard: true,
          asCoordinator: false,
        ),
      ).called(1);
      await bloc.close();
    });
  });
}
