import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/data/app_database.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:rond/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:rond/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:rond/features/sync/data/datasources/snapshot_local_datasource.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockClient extends Mock implements SupabaseClient {}

class _MockGoTrue extends Mock implements GoTrueClient {}

void main() {
  setUpAll(() {
    registerFallbackValue(UserAttributes());
  });

  late AppDatabase db;
  late _MockClient client;
  late _MockGoTrue goTrue;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    client = _MockClient();
    goTrue = _MockGoTrue();
    when(() => client.auth).thenReturn(goTrue);
    when(
      () => goTrue.onAuthStateChange,
    ).thenAnswer((_) => const Stream.empty());
  });

  tearDown(() => db.close());

  test(
    'AUTH-1, AUTH-2, AUTH-4, AUTH-6 AuthRepositoryImpl reads local user + coordinator places and clears on signOut',
    () async {
      final session = Session(
        accessToken: 'tok',
        tokenType: 'bearer',
        user: const User(
          id: 'auth1',
          appMetadata: {},
          userMetadata: {},
          aud: 'authenticated',
          createdAt: '2026-01-01',
        ),
      );
      Session? currentSession = session;
      when(() => goTrue.currentSession).thenAnswer((_) => currentSession);
      when(
        () => goTrue.signInWithPassword(
          email: '0911000001@rond.local',
          password: 'pw',
        ),
      ).thenAnswer(
        (_) async => AuthResponse(session: session, user: session.user),
      );
      when(() => goTrue.updateUser(any())).thenAnswer(
        (_) async => UserResponse.fromJson({'user': session.user.toJson()}),
      );
      when(() => goTrue.signOut(scope: SignOutScope.local)).thenAnswer((
        _,
      ) async {
        currentSession = null;
      });

      await DriftSnapshotLocalDataSource(db).replaceFromJson({
        'synced_at': '2026-11-25T06:00:00Z',
        'current_user_id': 'u1',
        'app_settings': {'time_zone': 'Africa/Nairobi'},
        'users': [
          {
            'id': 'u1',
            'name': 'Daniel',
            'phone': '0911000001',
            'is_general_admin': false,
            'has_smartphone': true,
            'is_active': true,
          },
        ],
        'places': [
          {
            'id': 'p1',
            'name': 'Market',
            'guards_per_slot': 1,
            'rotation_anchor_date': '2026-11-01',
          },
        ],
        'memberships': [
          {
            'id': 'm1',
            'place_id': 'p1',
            'user_id': 'u1',
            'is_coordinator': true,
            'is_guard': true,
          },
        ],
      });

      var onSignOutCalls = 0;
      final repo = AuthRepositoryImpl(
        SupabaseAuthRemoteDataSource(client),
        DriftAuthLocalDataSource(db),
        onSignOut: () async => onSignOutCalls++,
      );
      expect(
        await repo.signIn(phone: '0911-000-001', password: 'pw'),
        isA<Ok<void>>(),
      );
      expect(await repo.changePassword('newpass'), isA<Ok<void>>());

      final me = await repo.watchCurrentUser().first;
      expect(me!.name, 'daniel');
      expect(me.displayName, 'Daniel');
      expect(me.coordinatorPlaceIds, {'p1'});
      expect(me.hasSmartphone, isTrue);

      await repo.signOut();
      expect(onSignOutCalls, 1);
      expect(await repo.watchCurrentUser().first, isNull);
    },
  );

  test(
    'AUD-04 AuthRepositoryImpl clears local snapshot even if onSignOut throws',
    () async {
      Session? currentSession = Session(
        accessToken: 'tok',
        tokenType: 'bearer',
        user: const User(
          id: 'auth2',
          appMetadata: {},
          userMetadata: {},
          aud: 'authenticated',
          createdAt: '2026-01-01',
        ),
      );
      when(() => goTrue.currentSession).thenAnswer((_) => currentSession);
      when(() => goTrue.signOut(scope: SignOutScope.local)).thenAnswer((
        _,
      ) async {
        currentSession = null;
      });

      await DriftSnapshotLocalDataSource(db).replaceFromJson({
        'synced_at': '2026-11-25T06:00:00Z',
        'current_user_id': 'u2',
        'app_settings': {'time_zone': 'Africa/Nairobi'},
        'users': [
          {
            'id': 'u2',
            'name': 'Abebe Bikila',
            'phone': '0911000002',
            'is_general_admin': false,
            'has_smartphone': true,
            'is_active': true,
          },
        ],
        'places': [],
        'memberships': [],
      });

      var onSignOutCalled = false;
      final repo = AuthRepositoryImpl(
        SupabaseAuthRemoteDataSource(client),
        DriftAuthLocalDataSource(db),
        onSignOut: () async {
          onSignOutCalled = true;
          throw StateError('alarm cancel failed');
        },
      );
      expect(await repo.watchCurrentUser().first, isNotNull);
      await repo.signOut();
      expect(onSignOutCalled, isTrue);
      expect(await repo.watchCurrentUser().first, isNull);
    },
  );
}
