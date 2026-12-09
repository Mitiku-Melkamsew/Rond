import '../../../../core/result/failure.dart';
import '../../../../core/result/result.dart';
import '../repositories/auth_repository.dart';

/// AUTH-4: a user changes their own password while online.
class ChangePassword {
  ChangePassword(this._repo);
  final AuthRepository _repo;

  Future<Result<void>> call(
    String newPassword, {
    String? currentPassword,
  }) async {
    final minLen = currentPassword != null ? 8 : 6;
    if (newPassword.length < minLen) {
      return Err<void>(
        ValidationFailure(
          'Password must have at least $minLen characters',
        ),
      );
    }
    return _repo.changePassword(newPassword, currentPassword: currentPassword);
  }
}
