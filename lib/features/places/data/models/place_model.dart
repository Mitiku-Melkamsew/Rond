import '../../../../core/data/app_database.dart';
import '../../../../core/data/pg_codecs.dart';
import '../../domain/entities/place.dart';

abstract final class PlaceModel {
  static Place fromRow(PlaceRow r) => Place(
    id: r.id,
    name: r.name,
    guardsPerSlot: r.guardsPerSlot,
    rotationAnchorDate: PgCodecs.parseDate(r.rotationAnchorDate),
  );
}
