import 'package:drift/drift.dart';

import '../../../../core/data/app_database.dart';
import '../../domain/entities/place.dart';
import '../../domain/entities/slot.dart';
import '../models/place_model.dart';
import '../models/slot_model.dart';

abstract interface class PlacesLocalDataSource {
  Stream<List<Place>> watchPlaces();
  Stream<List<Slot>> watchSlots(String placeId);
  Stream<List<Slot>> watchAllSlots();
}

class DriftPlacesLocalDataSource implements PlacesLocalDataSource {
  DriftPlacesLocalDataSource(this._db);
  final AppDatabase _db;

  @override
  Stream<List<Place>> watchPlaces() =>
      (_db.select(_db.places)..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .watch()
          .map((rows) => [for (final r in rows) PlaceModel.fromRow(r)]);

  @override
  Stream<List<Slot>> watchSlots(String placeId) =>
      (_db.select(_db.placeSlots)
            ..where((t) => t.placeId.equals(placeId))
            ..orderBy([(t) => OrderingTerm.asc(t.position)]))
          .watch()
          .map((rows) => [for (final r in rows) SlotModel.fromRow(r)]);

  @override
  Stream<List<Slot>> watchAllSlots() => _db
      .select(_db.placeSlots)
      .watch()
      .map((rows) => [for (final r in rows) SlotModel.fromRow(r)]);
}
