import '../../../../core/result/result.dart';
import '../../../sync/domain/usecases/resync_after.dart';
import '../../../sync/domain/usecases/sync_snapshot.dart';
import '../repositories/members_repository.dart';
import 'user_validation.dart';

class UpdateUser {
  UpdateUser(this._repo, this._sync);
  final MembersRepository _repo;
  final SyncSnapshot _sync;

  Future<Result<void>> call({
    required String userId,
    required String firstName,
    required String lastName,
    required String phone,
    required bool hasSmartphone,
    required bool isGeneralAdmin,
    required bool isActive,
  }) async {
    final normalized = validateAndNormalizeUserInput(
      firstName: firstName,
      lastName: lastName,
      phone: phone,
      hasSmartphone: hasSmartphone,
      isGeneralAdmin: isGeneralAdmin,
    );
    if (normalized is Err<NormalizedUserInput>) {
      return Err<void>(normalized.failure);
    }
    final input = (normalized as Ok<NormalizedUserInput>).value;

    return resyncAfter(
      _sync,
      await _repo.updateUser(
        userId: userId,
        firstName: input.firstName,
        lastName: input.lastName,
        phone: input.digits,
        hasSmartphone: hasSmartphone,
        isGeneralAdmin: isGeneralAdmin,
        isActive: isActive,
      ),
    );
  }
}
