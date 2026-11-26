import '../../../../core/data/app_database.dart';
import '../../../../core/data/pg_codecs.dart';
import '../../domain/entities/slot.dart';

abstract final class SlotModel {
  static Slot fromRow(SlotRow r) => Slot(
    id: r.id,
    placeId: r.placeId,
    position: r.position,
    startTime: PgCodecs.parseTime(r.startTime),
    startDayOffset: r.startDayOffset,
    durationMinutes: r.durationMinutes,
  );
}
