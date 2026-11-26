import '../../../../core/result/result.dart';
import '../../../alarms/domain/usecases/reschedule_alarms.dart';
import '../repositories/sync_repository.dart';

/// SYN-1. After every successful sync the local alarms are rebuilt (ALM-3).
class SyncSnapshot {
  SyncSnapshot(this._repo, this._reschedule);
  final SyncRepository _repo;
  final RescheduleAlarms _reschedule;

  Future<Result<DateTime>> call() async {
    final r = await _repo.sync();
    if (r is Ok<DateTime>) {
      try {
        await _reschedule();
      } catch (_) {
        // alarms are best effort; a failure here must not break sync
      }
    }
    return r;
  }
}
