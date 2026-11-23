import 'package:drift/drift.dart';

import '../../../core/data/app_database.dart';
import '../domain/place.dart';
import '../domain/places_repository.dart';

Duration _parseTime(String hhmmss) {
  final p = hhmmss.split(':');
  return Duration(hours: int.parse(p[0]), minutes: int.parse(p[1]));
}

class PlacesRepositoryImpl implements PlacesRepository {
  PlacesRepositoryImpl(this._db);
  final AppDatabase _db;

  @override
  Stream<List<Place>> watchPlaces() =>
      (_db.select(
        _db.places,
      )..orderBy([(t) => OrderingTerm.asc(t.name)])).watch().map(
        (rows) => [
          for (final r in rows)
            Place(
              id: r.id,
              name: r.name,
              guardsPerSlot: r.guardsPerSlot,
              rotationAnchorDate: DateTime.parse(
                '${r.rotationAnchorDate}T00:00:00Z',
              ),
            ),
        ],
      );

  @override
  Stream<List<Slot>> watchSlots(String placeId) =>
      (_db.select(_db.placeSlots)
            ..where((t) => t.placeId.equals(placeId))
            ..orderBy([(t) => OrderingTerm.asc(t.position)]))
          .watch()
          .map(
            (rows) => [
              for (final r in rows)
                Slot(
                  id: r.id,
                  placeId: r.placeId,
                  position: r.position,
                  startTime: _parseTime(r.startTime),
                  startDayOffset: r.startDayOffset,
                  durationMinutes: r.durationMinutes,
                ),
            ],
          );
}
