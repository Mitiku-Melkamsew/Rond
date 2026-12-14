import 'package:drift/drift.dart';

import '../../../../core/data/app_database.dart';
import '../../../../core/util/share_latest.dart';
import '../../domain/entities/shift.dart';
import '../models/shift_model.dart';

abstract interface class ScheduleLocalDataSource {
  Stream<List<Shift>> watchShifts();
}

class DriftScheduleLocalDataSource implements ScheduleLocalDataSource {
  DriftScheduleLocalDataSource(this._db);
  final AppDatabase _db;

  /// One mapped stream shared by every watcher (see [shareLatest]).
  late final Stream<List<Shift>> _shifts = shareLatest(_watchShifts);

  @override
  Stream<List<Shift>> watchShifts() => _shifts;

  Stream<List<Shift>> _watchShifts() {
    final query = _db.select(_db.shifts).join([
      leftOuterJoin(
        _db.shiftGuards,
        _db.shiftGuards.shiftId.equalsExp(_db.shifts.id),
      ),
    ])..orderBy([OrderingTerm.asc(_db.shifts.startAt)]);

    return query.watch().map((rows) {
      final shifts = <String, ShiftRow>{};
      final guards = <String, List<String>>{};
      for (final row in rows) {
        final s = row.readTable(_db.shifts);
        shifts[s.id] = s;
        final list = guards.putIfAbsent(s.id, () => <String>[]);
        final g = row.readTableOrNull(_db.shiftGuards);
        if (g != null) list.add(g.userId);
      }
      return [
        for (final s in shifts.values)
          ShiftModel.fromRow(s, guards[s.id] ?? const []),
      ];
    });
  }
}
