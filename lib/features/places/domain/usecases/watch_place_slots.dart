import '../entities/slot.dart';
import '../repositories/places_repository.dart';

class WatchPlaceSlots {
  WatchPlaceSlots(this._places);
  final PlacesRepository _places;

  Stream<List<Slot>> call(String placeId) => _places.watchSlots(placeId);
}
