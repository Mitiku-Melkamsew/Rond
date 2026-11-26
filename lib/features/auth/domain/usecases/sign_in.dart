import '../../../../core/result/result.dart';
import '../repositories/auth_repository.dart';

class SignIn {
  SignIn(this._repo);
  final AuthRepository _repo;

  Future<Result<void>> call({
    required String phone,
    required String password,
  }) => _repo.signIn(phone: phone, password: password);
}
