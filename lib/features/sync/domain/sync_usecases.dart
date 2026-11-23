import '../../../core/result/result.dart';
import 'sync_repository.dart';

class SyncSnapshot {
  SyncSnapshot(this._repo);
  final SyncRepository _repo;
  Future<Result<DateTime>> call() => _repo.sync();
}

class WatchLastSynced {
  WatchLastSynced(this._repo);
  final SyncRepository _repo;
  Stream<DateTime?> call() => _repo.watchLastSynced();
}
