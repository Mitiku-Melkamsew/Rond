import '../entities/place.dart';
import '../repositories/places_repository.dart';

class WatchPlace {
  WatchPlace(this._places);
  final PlacesRepository _places;

  Stream<Place?> call(String placeId) => _places.watchPlaces().map(
    (l) => l.where((p) => p.id == placeId).firstOrNull,
  );
}
