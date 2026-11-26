import '../entities/current_user.dart';
import '../repositories/auth_repository.dart';

class WatchCurrentUser {
  WatchCurrentUser(this._repo);
  final AuthRepository _repo;

  Stream<CurrentUser?> call() => _repo.watchCurrentUser();
}
