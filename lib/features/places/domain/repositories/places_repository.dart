import '../../../../core/result/result.dart';
import '../entities/place.dart';
import '../entities/slot.dart';

abstract interface class PlacesRepository {
  Stream<List<Place>> watchPlaces();
  Stream<List<Slot>> watchSlots(String placeId);
  Stream<List<Slot>> watchAllSlots();

  // Online-only writes (SHF-5). Enforced server-side via RLS.
  Future<Result<String>> createPlace({
    required String name,
    required int guardsPerSlot,
    required DateTime anchorDate,
  });

  Future<Result<void>> updatePlace({
    required String id,
    String? name,
    int? guardsPerSlot,
    DateTime? anchorDate,
  });

  Future<Result<void>> deletePlace(String id);

  Future<Result<void>> addSlot({
    required String placeId,
    required int position,
    required Duration startTime,
    required int startDayOffset,
    required int durationMinutes,
  });

  Future<Result<void>> updateSlot({
    required String id,
    required Duration startTime,
    required int startDayOffset,
    required int durationMinutes,
  });

  Future<Result<void>> deleteSlot(String id);

  Future<Result<void>> reorderSlots(String placeId, List<String> slotIds);
}
