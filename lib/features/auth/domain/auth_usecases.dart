import '../../../core/result/result.dart';
import 'auth_repository.dart';
import 'current_user.dart';

class SignIn {
  SignIn(this._repo);
  final AuthRepository _repo;
  Future<Result<void>> call({
    required String phone,
    required String password,
  }) => _repo.signIn(phone: phone, password: password);
}

class SignOut {
  SignOut(this._repo);
  final AuthRepository _repo;
  Future<void> call() => _repo.signOut();
}

class WatchCurrentUser {
  WatchCurrentUser(this._repo);
  final AuthRepository _repo;
  Stream<CurrentUser?> call() => _repo.watchCurrentUser();
}
