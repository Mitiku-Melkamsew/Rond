import '../entities/place.dart';
import '../repositories/places_repository.dart';

class WatchPlaces {
  WatchPlaces(this._places);
  final PlacesRepository _places;

  Stream<List<Place>> call() => _places.watchPlaces();
}
