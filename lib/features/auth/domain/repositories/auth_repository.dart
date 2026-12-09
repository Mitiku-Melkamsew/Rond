import '../../../../core/result/result.dart';
import '../entities/current_user.dart';

abstract interface class AuthRepository {
  Future<Result<void>> signIn({
    required String phone,
    required String password,
  });

  Future<void> signOut();

  Future<Result<void>> changePassword(
    String newPassword, {
    String? currentPassword,
  });

  Future<Result<void>> updateProfile({
    required String firstName,
    required String lastName,
    required String phone,
  }) async => const Ok<void>(null);

  /// Returns true if synced immediately, false if saved offline and queued for next sync.
  Future<Result<bool>> setMyAvailability({
    DateTime? until,
    String? reason,
  }) async => const Ok<bool>(true);

  /// True if the device still holds a local snapshot but lost its auth session remotely.
  Stream<bool> watchSessionEnded() => Stream.value(false);

  /// Clears local session-ended state after user acknowledges it.
  Future<void> acknowledgeSessionEnded() async {}

  /// Derived from the local snapshot, so it works offline. Emits null when logged out.
  Stream<CurrentUser?> watchCurrentUser();
}
