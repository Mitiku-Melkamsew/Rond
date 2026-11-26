import '../../../../core/result/result.dart';

abstract interface class SyncRepository {
  /// Downloads a full snapshot and replaces the local copy atomically (SYN-1, SYN-3).
  Future<Result<DateTime>> sync();

  Stream<DateTime?> watchLastSynced();
}
