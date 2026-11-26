import '../../../../core/result/failure.dart';
import '../../../../core/result/result.dart';
import '../repositories/auth_repository.dart';

/// AUTH-4: a user changes their own password while online.
class ChangePassword {
  ChangePassword(this._repo);
  final AuthRepository _repo;

  Future<Result<void>> call(String newPassword) async {
    if (newPassword.length < 6) {
      return const Err<void>(
        ValidationFailure('Password must have at least 6 characters'),
      );
    }
    return _repo.changePassword(newPassword);
  }
}
