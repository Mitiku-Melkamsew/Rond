import '../../../../core/result/failure.dart';
import '../../../../core/result/result.dart';
import '../../../../core/text/name_casing.dart';
import '../../../sync/domain/usecases/resync_after.dart';
import '../../../sync/domain/usecases/sync_snapshot.dart';
import '../repositories/members_repository.dart';
import 'user_validation.dart';

class CreateUser {
  CreateUser(this._repo, this._sync);
  final MembersRepository _repo;
  final SyncSnapshot _sync;

  Future<Result<String>> call({
    required String firstName,
    required String lastName,
    required String phone,
    required bool hasSmartphone,
    String? password,
    bool isGeneralAdmin = false,
  }) async {
    final normalized = validateAndNormalizeUserInput(
      firstName: firstName,
      lastName: lastName,
      phone: phone,
      hasSmartphone: hasSmartphone,
      isGeneralAdmin: isGeneralAdmin,
    );
    if (normalized is Err<NormalizedUserInput>) {
      return Err<String>(normalized.failure);
    }
    final input = (normalized as Ok<NormalizedUserInput>).value;

    final resolvedPassword = hasSmartphone
        ? ((password != null && password.isNotEmpty)
              ? password
              : NameCasing.predictInitialPassword(
                  firstName: input.firstName,
                  phone: input.digits,
                ))
        : null;
    if (hasSmartphone && (resolvedPassword ?? '').length < 6) {
      return const Err<String>(
        ValidationFailure('Password must have at least 6 characters'),
      );
    }

    final created = await resyncAfter(
      _sync,
      await _repo.createUser(
        firstName: input.firstName,
        lastName: input.lastName,
        phone: input.digits,
        hasSmartphone: hasSmartphone,
        password: resolvedPassword,
        isGeneralAdmin: isGeneralAdmin,
      ),
    );
    if (created is Err<void>) return Err<String>(created.failure);
    return Ok<String>(resolvedPassword ?? '');
  }
}
