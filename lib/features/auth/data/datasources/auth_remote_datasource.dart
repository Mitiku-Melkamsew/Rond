import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/phone_email.dart';

abstract interface class AuthRemoteDataSource {
  Future<void> signIn({required String phone, required String password});
  Future<void> updatePassword(String newPassword);
  Future<void> signOutLocal();
  bool get hasSession;
  Stream<bool> watchHasSession();
}

class SupabaseAuthRemoteDataSource implements AuthRemoteDataSource {
  SupabaseAuthRemoteDataSource(this._client);
  final SupabaseClient _client;

  @override
  bool get hasSession => _client.auth.currentSession != null;

  @override
  Stream<bool> watchHasSession() async* {
    yield hasSession;
    yield* _client.auth.onAuthStateChange.map((e) => e.session != null);
  }

  @override
  Future<void> signIn({required String phone, required String password}) =>
      _client.auth.signInWithPassword(
        email: phoneToEmail(phone),
        password: password,
      );

  @override
  Future<void> updatePassword(String newPassword) =>
      _client.auth.updateUser(UserAttributes(password: newPassword));

  @override
  Future<void> signOutLocal() =>
      _client.auth.signOut(scope: SignOutScope.local);
}
