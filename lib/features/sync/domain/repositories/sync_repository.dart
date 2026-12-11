import '../../../../core/result/result.dart';
import '../entities/shift_change.dart';

abstract interface class SyncRepository {
  /// Downloads a full snapshot and replaces the local copy atomically (SYN-1, SYN-3).
  Future<Result<DateTime>> sync();

  Stream<DateTime?> watchLastSynced();

  Stream<List<ShiftChange>> watchShiftChanges() => Stream.value(const []);

  Future<void> markShiftChangesSeen({String? placeId, bool? forMe}) async {}
}
