import '../repositories/sync_repository.dart';

class WatchLastSynced {
  WatchLastSynced(this._repo);
  final SyncRepository _repo;

  Stream<DateTime?> call() => _repo.watchLastSynced();
}
