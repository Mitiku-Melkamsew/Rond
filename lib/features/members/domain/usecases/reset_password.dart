import '../../../../core/result/failure.dart';
import '../../../../core/result/result.dart';
import '../repositories/members_repository.dart';

class ResetPassword {
  ResetPassword(this._repo);
  final MembersRepository _repo;

  Future<Result<void>> call({
    required String userId,
    required String password,
  }) async {
    if (password.length < 6) {
      return const Err<void>(
        ValidationFailure('Password must have at least 6 characters'),
      );
    }
    return _repo.resetPassword(userId: userId, password: password);
  }
}
