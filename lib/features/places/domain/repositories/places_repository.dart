import '../../../../core/result/result.dart';
import '../entities/place.dart';
import '../entities/slot.dart';
import '../entities/slot_draft.dart';

abstract interface class PlacesRepository {
  Stream<List<Place>> watchPlaces();
  Stream<List<Slot>> watchSlots(String placeId);
  Stream<List<Slot>> watchAllSlots();

  // Online-only writes (SHF-5). Enforced server-side via RLS.
  Future<Result<String>> createPlace({required String name});

  Future<Result<void>> updatePlace({required String id, String? name});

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

  Future<Result<void>> replaceSlots({
    required String placeId,
    required List<SlotDraft> slots,
  });
}
