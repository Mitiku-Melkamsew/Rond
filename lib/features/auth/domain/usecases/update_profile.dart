import '../../../../core/result/failure.dart';
import '../../../../core/result/result.dart';
import '../repositories/auth_repository.dart';

class UpdateProfile {
  UpdateProfile(this._repo);
  final AuthRepository _repo;

  Future<Result<void>> call({
    required String firstName,
    required String lastName,
    required String phone,
  }) async {
    if (firstName.trim().isEmpty) {
      return const Err<void>(ValidationFailure('Enter your first name.'));
    }
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 6 || digits.length > 15) {
      return const Err<void>(
        ValidationFailure('Enter a valid phone number.'),
      );
    }
    return _repo.updateProfile(
      firstName: firstName,
      lastName: lastName,
      phone: digits,
    );
  }
}
