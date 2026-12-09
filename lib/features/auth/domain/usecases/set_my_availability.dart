import '../../../../core/result/result.dart';
import '../repositories/auth_repository.dart';

class SetMyAvailability {
  SetMyAvailability(this._repo);
  final AuthRepository _repo;

  /// Marks the user unavailable until [until] (or available again when [until] is null).
  /// Returns true when synced immediately, false when queued offline.
  Future<Result<bool>> call({DateTime? until, String? reason}) =>
      _repo.setMyAvailability(until: until, reason: reason);
}
