import '../../../../core/result/result.dart';
import '../entities/current_user.dart';

abstract interface class AuthRepository {
  Future<Result<void>> signIn({
    required String phone,
    required String password,
  });

  Future<void> signOut();

  Future<Result<void>> changePassword(String newPassword);

  /// Derived from the local snapshot, so it works offline. Emits null when logged out.
  Stream<CurrentUser?> watchCurrentUser();
}
