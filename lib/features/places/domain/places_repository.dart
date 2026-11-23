import 'place.dart';

abstract interface class PlacesRepository {
  Stream<List<Place>> watchPlaces();
  Stream<List<Slot>> watchSlots(String placeId);
}
