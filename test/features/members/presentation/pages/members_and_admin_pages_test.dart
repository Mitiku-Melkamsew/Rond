import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/app/injection.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/core/theme/app_theme.dart';
import 'package:rond/features/auth/domain/entities/current_user.dart';
import 'package:rond/features/auth/domain/entities/permissions.dart';
import 'package:rond/features/auth/presentation/blocs/auth_bloc.dart';
import 'package:rond/features/auth/presentation/blocs/auth_event.dart';
import 'package:rond/features/auth/presentation/blocs/auth_state.dart';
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
import 'package:rond/features/members/presentation/blocs/admin_users_bloc.dart';
import 'package:rond/features/members/presentation/blocs/members_bloc.dart';
import 'package:rond/features/members/presentation/blocs/user_form_bloc.dart';
import 'package:rond/features/members/presentation/pages/add_member_page.dart';
import 'package:rond/features/members/presentation/pages/add_user_page.dart';
import 'package:rond/features/members/presentation/pages/admin_users_page.dart';
import 'package:rond/features/members/presentation/pages/edit_user_page.dart';
import 'package:rond/features/members/presentation/pages/members_page.dart';
import 'package:rond/features/places/domain/entities/place.dart';
import 'package:rond/features/places/domain/entities/slot.dart';
import 'package:rond/features/places/domain/usecases/watch_places.dart';
import 'package:rond/features/schedule/domain/entities/affected_guard.dart';
import 'package:rond/features/schedule/presentation/pages/affected_guards_page.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_bloc.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_event.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_state.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockSyncBloc extends MockBloc<SyncStatusEvent, SyncStatus>
    implements SyncStatusBloc {}

class _MockWatchMembers extends Mock implements WatchMembers {}

class _MockMoveMember extends Mock implements MoveMember {}

class _MockUpdateMembership extends Mock implements UpdateMembership {}

class _MockRemoveMember extends Mock implements RemoveMember {}

class _MockCountUpcomingShifts extends Mock implements CountUpcomingShifts {}

class _MockWatchAddable extends Mock implements WatchAddableUsers {}

class _MockAddMembers extends Mock implements AddMembers {}

class _MockWatchUserAdmin extends Mock implements WatchUserAdminItems {}

class _MockResetPw extends Mock implements ResetPassword {}

class _MockSetActive extends Mock implements SetUserActive {}

class _MockSetAvailability extends Mock implements SetUserAvailability {}

class _MockCreateUser extends Mock implements CreateUser {}

class _MockUpdateUser extends Mock implements UpdateUser {}

class _MockWatchPlaces extends Mock implements WatchPlaces {}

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

  const admin = CurrentUser(
    id: 'ga',
    name: 'Admin',
    phone: '0911',
    isGeneralAdmin: true,
    coordinatorPlaceIds: {},
  );
  const slot = Slot(
    id: 's0',
    placeId: 'p1',
    position: 0,
    startTime: Duration(hours: 18),
    startDayOffset: 0,
    durationMinutes: 180,
  );
  const uActive = AppUser(
    id: 'u1',
    firstName: 'adane',
    lastName: 'kebede',
    name: 'adane kebede',
    phone: '0911000001',
    isGeneralAdmin: false,
    hasSmartphone: true,
    isActive: true,
  );
  const uFixedDormant = AppUser(
    id: 'u2',
    firstName: 'mulugeta',
    lastName: 'abebe',
    name: 'mulugeta abebe',
    phone: '0922000002',
    isGeneralAdmin: false,
    hasSmartphone: false,
    isActive: false,
  );

  late _MockAuthBloc authBloc;
  late _MockSyncBloc syncBloc;
  late _MockWatchPlaces watchPlaces;

  setUp(() async {
    await sl.reset();
    authBloc = _MockAuthBloc();
    syncBloc = _MockSyncBloc();
    watchPlaces = _MockWatchPlaces();
    when(() => authBloc.state).thenReturn(const Authenticated(admin));
    when(() => syncBloc.state).thenReturn(const SyncStatus(isOnline: true));
    when(() => watchPlaces()).thenAnswer((_) => Stream.value(const <Place>[]));
    sl
      ..registerSingleton<Permissions>(const Permissions())
      ..registerSingleton<WatchPlaces>(watchPlaces);
  });

  tearDown(() => sl.reset());

  Future<GoRouter> pumpRouted(WidgetTester tester, Widget child) async {
    final router = GoRouter(
      initialLocation: '/root',
      routes: [
        GoRoute(
          path: '/root',
          builder: (ctx, _) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => ctx.push('/home'),
                child: const Text('Go'),
              ),
            ),
          ),
        ),
        GoRoute(path: '/home', builder: (_, _) => child),
        GoRoute(
          path: '/affected',
          builder: (_, s) => AffectedGuardsPage(
            rows: (s.extra as List<AffectedRow>?) ?? const [],
          ),
        ),
        GoRoute(
          path: '/manage/place/:id/members/add',
          builder: (_, _) => const Scaffold(body: Text('AddMemberRoute')),
        ),
        GoRoute(
          path: '/manage/place/:id/rotation',
          builder: (_, _) => const Scaffold(body: Text('RotationRoute')),
        ),
        GoRoute(
          path: '/manage/users/add',
          builder: (_, _) => const Scaffold(body: Text('AddUserRoute')),
        ),
        GoRoute(
          path: '/manage/users/:userId/edit',
          builder: (_, s) => EditUserPage(item: s.extra as UserAdminItem),
        ),
      ],
    );
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<SyncStatusBloc>.value(value: syncBloc),
        ],
        child: MaterialApp.router(
          key: UniqueKey(),
          theme: buildAppTheme(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets(
    'MEM-1 MembersPage exercises menu actions, fixed-slot sheet, error banner, and removal flow',
    (tester) async {
      final wm = _MockWatchMembers();
      final move = _MockMoveMember();
      final upd = _MockUpdateMembership();
      final remove = _MockRemoveMember();
      final count = _MockCountUpcomingShifts();

      const items = [
        MemberItem(
          Membership(
            id: 'm1',
            placeId: 'p1',
            userId: 'u1',
            isCoordinator: false,
            isGuard: true,
            rotationOrder: 0,
          ),
          uActive,
          null,
        ),
        MemberItem(
          Membership(
            id: 'm2',
            placeId: 'p1',
            userId: 'u2',
            isCoordinator: true,
            isGuard: true,
            rotationOrder: 1,
          ),
          uFixedDormant,
          slot,
        ),
      ];

      when(
        () => wm('p1'),
      ).thenAnswer((_) => Stream.value(const MembersData(items, [slot])));
      when(
        () => move(placeId: 'p1', membershipId: 'm1', delta: 1),
      ).thenAnswer((_) async => const Err<void>(OfflineFailure()));
      when(() => upd(any())).thenAnswer((_) async => const Ok<void>(null));
      when(() => count('u1', placeId: 'p1')).thenAnswer((_) async => 2);
      when(() => remove('m1')).thenAnswer((_) async => const Ok<void>(null));

      sl.registerFactory<MembersBloc>(
        () => MembersBloc(wm, move, upd, remove, count),
      );

      final router = await pumpRouted(tester, const MembersPage(placeId: 'p1'));
      expect(find.text('Rotation 1'), findsOneWidget);
      expect(find.text('Unavailable'), findsOneWidget);

      // Open member detail page
      await tester.tap(find.text('Adane Kebede'));
      await tester.pumpAndSettle();

      // Move down via Rotation order sheet (shows error snackbar)
      await tester.scrollUntilVisible(find.text('Rotation order'), 200);
      await tester.tap(find.text('Rotation order'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Move down'));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);
      ScaffoldMessenger.of(
        tester.element(find.byType(SnackBar)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      // Set fixed slot sheet
      await tester.scrollUntilVisible(find.text('Fixed slot'), 200);
      await tester.tap(find.text('Fixed slot'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('None (rotates each night)'));
      await tester.pumpAndSettle();
      verify(() => upd(any())).called(1);

      // Toggle coordinator
      await tester.scrollUntilVisible(find.text('Coordinator'), 200);
      await tester.tap(find.text('Coordinator'));
      await tester.pumpAndSettle();

      // Remove -> confirm -> /affected
      await tester.scrollUntilVisible(find.text('Remove from place'), 200);
      await tester.tap(find.text('Remove from place'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(find.text('Call these guards'), findsOneWidget);
      router.dispose();
    },
  );

  testWidgets(
    'MEM-1 AddMemberPage exercises search, selection, role switches, and submit',
    (tester) async {
      final watch = _MockWatchAddable();
      final add = _MockAddMembers();
      when(
        () => watch('p1'),
      ).thenAnswer((_) => Stream.value(const [uActive, uFixedDormant]));
      when(
        () => add(
          placeId: 'p1',
          userIds: any(named: 'userIds'),
          asGuard: any(named: 'asGuard'),
          asCoordinator: any(named: 'asCoordinator'),
        ),
      ).thenAnswer((_) async => const Ok<void>(null));
      sl.registerFactory<AddMemberBloc>(() => AddMemberBloc(watch, add));

      final router = await pumpRouted(
        tester,
        const AddMemberPage(placeId: 'p1'),
      );
      await tester.enterText(find.byType(TextField).first, 'adane');
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox).first);
      await tester.tap(find.byType(CheckboxListTile).at(0));
      await tester.tap(find.byType(CheckboxListTile).at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add 1'));
      await tester.pumpAndSettle();
      verify(
        () => add(
          placeId: 'p1',
          userIds: const ['u1'],
          asGuard: false,
          asCoordinator: true,
        ),
      ).called(1);
      router.dispose();
    },
  );

  testWidgets(
    'AVL-3 AdminUsersPage switch changes guard availability, not account status',
    (tester) async {
      final watchUsers = _MockWatchUserAdmin();
      final reset = _MockResetPw();
      final setActive = _MockSetActive();
      final setAvailability = _MockSetAvailability();
      when(
        () => watchUsers(),
      ).thenAnswer((_) => Stream.value(const [UserAdminItem(uActive, 2)]));
      when(
        () => setAvailability(
          userId: 'u1',
          until: any(named: 'until'),
          reason: any(named: 'reason'),
        ),
      ).thenAnswer((_) async => const Ok<void>(null));
      sl.registerFactory<AdminUsersBloc>(
        () => AdminUsersBloc(watchUsers, reset, setActive, setAvailability),
      );

      final router = await pumpRouted(tester, const AdminUsersPage());
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('In 3 days'));
      await tester.pumpAndSettle();

      verify(
        () => setAvailability(
          userId: 'u1',
          until: any(named: 'until'),
          reason: null,
        ),
      ).called(1);
      verifyNever(() => setActive(userId: any(named: 'userId'), active: false));
      router.dispose();
    },
  );

  testWidgets(
    'USR-1 AdminUsersPage edit page and AddUserPage custom password + validation',
    (tester) async {
      tester.view
        ..physicalSize = const Size(800, 1400)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final watchUsers = _MockWatchUserAdmin();
      final reset = _MockResetPw();
      final setActive = _MockSetActive();
      final setAvailability = _MockSetAvailability();
      final create = _MockCreateUser();
      final update = _MockUpdateUser();

      when(
        () => watchUsers(),
      ).thenAnswer((_) => Stream.value(const [UserAdminItem(uActive, 0)]));
      when(
        () => create(
          firstName: any(named: 'firstName'),
          lastName: any(named: 'lastName'),
          phone: any(named: 'phone'),
          hasSmartphone: any(named: 'hasSmartphone'),
          password: any(named: 'password'),
          isGeneralAdmin: any(named: 'isGeneralAdmin'),
        ),
      ).thenAnswer(
        (_) async => const Err<String>(ValidationFailure('Invalid user')),
      );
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
      ).thenAnswer(
        (_) async => const Err<void>(ValidationFailure('Invalid phone')),
      );

      sl
        ..registerFactory<AdminUsersBloc>(
          () => AdminUsersBloc(watchUsers, reset, setActive, setAvailability),
        )
        ..registerFactory<UserFormBloc>(() => UserFormBloc(create, update));

      final r1 = await pumpRouted(tester, const AdminUsersPage());
      await tester.tap(find.text('Adane Kebede'));
      await tester.pumpAndSettle();
      expect(find.text('Reset password'), findsOneWidget);
      expect(find.text('Account active'), findsOneWidget);
      expect(find.text('Deactivate account'), findsOneWidget);
      final boxes = find.byType(CheckboxListTile);
      await tester.tap(boxes.at(1));
      await tester.tap(boxes.at(0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(find.text('Invalid phone'), findsOneWidget);
      r1.pop();
      await tester.pumpAndSettle();
      r1.dispose();

      final r2 = await pumpRouted(tester, const AddUserPage());
      expect(find.text('Add to place (optional)'), findsOneWidget);
      expect(find.text('Use custom password instead'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Create user'));
      await tester.pumpAndSettle();
      expect(find.text('Invalid user'), findsOneWidget);
      r2.dispose();
    },
  );
}
