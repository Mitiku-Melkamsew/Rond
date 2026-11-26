import '../../../../core/data/app_database.dart';
import '../../../../core/data/pg_codecs.dart';
import '../../domain/entities/shift.dart';

abstract final class ShiftModel {
  static Shift fromRow(ShiftRow s, List<String> guardIds) => Shift(
    id: s.id,
    placeId: s.placeId,
    slotId: s.slotId,
    nightDate: s.nightDate == null ? null : PgCodecs.parseDate(s.nightDate!),
    start: s.startAt.toUtc(),
    end: s.endAt.toUtc(),
    source: s.source == 'manual' ? ShiftSource.manual : ShiftSource.generated,
    guardIds: guardIds,
  );
}
