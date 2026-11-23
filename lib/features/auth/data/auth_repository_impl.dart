import 'package:drift/drift.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/data/app_database.dart';
import '../../../core/data/error_mapper.dart';
import '../../../core/result/result.dart';
import '../domain/auth_repository.dart';
import '../domain/current_user.dart';
import 'phone_email.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._client, this._db);
  final SupabaseClient _client;
  final AppDatabase _db;

  @override
  Future<Result<void>> signIn({
    required String phone,
    required String password,
  }) async {
    try {
      await _client.auth.signInWithPassword(
        email: phoneToEmail(phone),
        password: password,
      );
      return const Ok<void>(null);
    } catch (e) {
      return Err<void>(mapError(e));
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut(scope: SignOutScope.local); // works offline
    } catch (_) {}
    await _db.clearSnapshot(); // AUTH-6
  }

  /// "Who am I" comes from the local snapshot, so the app opens offline (AUTH-2).
  @override
  Stream<CurrentUser?> watchCurrentUser() =>
      _db.select(_db.syncStates).watchSingleOrNull().asyncMap((state) async {
        if (_client.auth.currentSession == null) return null;
        final id = state?.currentUserId;
        if (id == null) return null;
        final user = await (_db.select(
          _db.users,
        )..where((t) => t.id.equals(id))).getSingleOrNull();
        if (user == null || !user.isActive) return null;
        final coordinated =
            await (_db.select(_db.memberships)..where(
                  (m) => m.userId.equals(id) & m.isCoordinator.equals(true),
                ))
                .get();
        return CurrentUser(
          id: user.id,
          name: user.name,
          phone: user.phone,
          isGeneralAdmin: user.isGeneralAdmin,
          coordinatorPlaceIds: {for (final m in coordinated) m.placeId},
        );
      });
}
