import '../../../../core/data/error_mapper.dart';
import '../../../../core/data/write_helpers.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/shift.dart';
import '../../domain/repositories/schedule_repository.dart';
import '../datasources/schedule_local_datasource.dart';
import '../datasources/schedule_remote_datasource.dart';

class ScheduleRepositoryImpl implements ScheduleRepository {
  ScheduleRepositoryImpl(this._local, this._remote);

  final ScheduleLocalDataSource _local;
  final ScheduleRemoteDataSource _remote;

  @override
  Stream<List<Shift>> watchShifts() => _local.watchShifts();

  @override
  Future<Result<void>> saveShift({
    required String shiftId,
    required DateTime start,
    required DateTime end,
    required List<String> guardIds,
  }) async {
    try {
      await _remote.saveShift(
        shiftId: shiftId,
        start: start,
        end: end,
        guardIds: guardIds,
      );
      return const Ok<void>(null);
    } catch (e) {
      return Err<void>(mapError(e));
    }
  }

  @override
  Future<Result<void>> deleteShift(String shiftId) =>
      guardedWrite(() => _remote.deleteShift(shiftId), expectRows: true);

  @override
  Future<Result<void>> replaceGeneratedShifts({
    required String placeId,
    required DateTime from,
    required DateTime to,
    required List<GeneratedShift> shifts,
    bool overwriteManual = false,
  }) async {
    try {
      await _remote.replaceGeneratedShifts(
        placeId: placeId,
        from: from,
        to: to,
        shifts: shifts,
        overwriteManual: overwriteManual,
      );
      return const Ok<void>(null);
    } catch (e) {
      return Err<void>(mapError(e));
    }
  }
}
