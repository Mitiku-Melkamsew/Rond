import '../../../../core/result/failure.dart';
import '../../../../core/result/result.dart';
import '../../../sync/domain/usecases/resync_after.dart';
import '../../../sync/domain/usecases/sync_snapshot.dart';
import '../repositories/settings_repository.dart';

/// A-1: the one community time zone. [_isValidZone] checks the IANA name before saving.
class SetTimeZone {
  SetTimeZone(this._repo, this._sync, this._isValidZone);
  final SettingsRepository _repo;
  final SyncSnapshot _sync;
  final bool Function(String zoneName) _isValidZone;

  Future<Result<void>> call(String zoneName) async {
    final z = zoneName.trim();
    if (!_isValidZone(z)) {
      return const Err<void>(
        ValidationFailure(
          'Unknown time zone. Use a name like Africa/Addis_Ababa',
        ),
      );
    }
    return resyncAfter(_sync, await _repo.setTimeZone(z));
  }
}
