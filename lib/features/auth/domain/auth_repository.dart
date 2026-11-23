import '../../../core/result/result.dart';
import 'current_user.dart';

abstract interface class AuthRepository {
  Future<Result<void>> signIn({
    required String phone,
    required String password,
  });
  Future<void> signOut();

  /// Derived from the local snapshot, so it works offline. Emits null when logged out.
  Stream<CurrentUser?> watchCurrentUser();
}
