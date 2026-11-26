import '../../../../core/data/error_mapper.dart';
import '../../../../core/data/write_helpers.dart';
import '../../../../core/result/result.dart';
import '../../../../core/text/name_casing.dart';
import '../../domain/entities/place.dart';
import '../../domain/entities/slot.dart';
import '../../domain/repositories/places_repository.dart';
import '../datasources/places_local_datasource.dart';
import '../datasources/places_remote_datasource.dart';

class PlacesRepositoryImpl implements PlacesRepository {
  PlacesRepositoryImpl(this._local, this._remote);
  final PlacesLocalDataSource _local;
  final PlacesRemoteDataSource _remote;

  @override
  Stream<List<Place>> watchPlaces() => _local.watchPlaces();

  @override
  Stream<List<Slot>> watchSlots(String placeId) => _local.watchSlots(placeId);

  @override
  Stream<List<Slot>> watchAllSlots() => _local.watchAllSlots();

  @override
  Future<Result<String>> createPlace({
    required String name,
    required int guardsPerSlot,
    required DateTime anchorDate,
  }) async {
    try {
      final id = await _remote.createPlace(
        name: NameCasing.normalizeForDb(name),
        guardsPerSlot: guardsPerSlot,
        anchorDate: anchorDate,
      );
      return Ok(id);
    } catch (e) {
      return Err(mapError(e));
    }
  }

  @override
  Future<Result<void>> updatePlace({
    required String id,
    String? name,
    int? guardsPerSlot,
    DateTime? anchorDate,
  }) => guardedWrite(
    () => _remote.updatePlace(
      id: id,
      name: name == null ? null : NameCasing.normalizeForDb(name),
      guardsPerSlot: guardsPerSlot,
      anchorDate: anchorDate,
    ),
    expectRows: true,
  );

  @override
  Future<Result<void>> deletePlace(String id) =>
      guardedWrite(() => _remote.deletePlace(id), expectRows: true);

  @override
  Future<Result<void>> addSlot({
    required String placeId,
    required int position,
    required Duration startTime,
    required int startDayOffset,
    required int durationMinutes,
  }) => guardedWrite(
    () => _remote.addSlot(
      placeId: placeId,
      position: position,
      startTime: startTime,
      startDayOffset: startDayOffset,
      durationMinutes: durationMinutes,
    ),
  );

  @override
  Future<Result<void>> updateSlot({
    required String id,
    required Duration startTime,
    required int startDayOffset,
    required int durationMinutes,
  }) => guardedWrite(
    () => _remote.updateSlot(
      id: id,
      startTime: startTime,
      startDayOffset: startDayOffset,
      durationMinutes: durationMinutes,
    ),
    expectRows: true,
  );

  @override
  Future<Result<void>> deleteSlot(String id) =>
      guardedWrite(() => _remote.deleteSlot(id), expectRows: true);

  @override
  Future<Result<void>> reorderSlots(String placeId, List<String> slotIds) =>
      guardedWrite(() => _remote.reorderSlots(placeId, slotIds));
}
