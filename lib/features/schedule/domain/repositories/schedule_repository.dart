import '../../../../core/result/result.dart';
import '../entities/shift.dart';

abstract interface class ScheduleRepository {
  Stream<List<Shift>> watchShifts();

  /// Online only (SHF-5). Calls the backend RPC save_shift; marks the shift manual.
  Future<Result<void>> saveShift({
    required String shiftId,
    required DateTime start,
    required DateTime end,
    required List<String> guardIds,
  });

  /// Online only. Deletes a future/current shift (used to remove stale manual overrides).
  Future<Result<void>> deleteShift(String shiftId);

  /// Online only (ROT-4). Calls the backend RPC replace_generated_shifts.
  Future<Result<void>> replaceGeneratedShifts({
    required String placeId,
    required DateTime from,
    required DateTime to,
    required List<GeneratedShift> shifts,
    bool overwriteManual = false,
  });
}
