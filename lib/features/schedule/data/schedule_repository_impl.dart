import 'package:drift/drift.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/data/app_database.dart';
import '../../../core/data/error_mapper.dart';
import '../../../core/result/result.dart';
import '../domain/schedule_repository.dart';
import '../domain/shift.dart';

class ScheduleRepositoryImpl implements ScheduleRepository {
  ScheduleRepositoryImpl(this._db, this._client);
  final AppDatabase _db;
  final SupabaseClient _client;

  @override
  Stream<List<Shift>> watchShifts() {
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
          Shift(
            id: s.id,
            placeId: s.placeId,
            slotId: s.slotId,
            nightDate: s.nightDate == null
                ? null
                : DateTime.parse('${s.nightDate}T00:00:00Z'),
            start: s.startAt.toUtc(),
            end: s.endAt.toUtc(),
            source: s.source == 'manual'
                ? ShiftSource.manual
                : ShiftSource.generated,
            guardIds: guards[s.id] ?? const [],
          ),
      ];
    });
  }

  @override
  Future<Result<void>> saveShift({
    required String shiftId,
    required DateTime start,
    required DateTime end,
    required List<String> guardIds,
  }) async {
    try {
      await _client.rpc(
        'save_shift',
        params: {
          'p_shift_id': shiftId,
          'p_start_at': start.toUtc().toIso8601String(),
          'p_end_at': end.toUtc().toIso8601String(),
          'p_guard_ids': guardIds,
        },
      );
      return const Ok<void>(null);
    } catch (e) {
      return Err<void>(mapError(e));
    }
  }

  @override
  Future<Result<void>> replaceGeneratedShifts({
    required String placeId,
    required DateTime from,
    required DateTime to,
    required List<GeneratedShift> shifts,
  }) async {
    try {
      await _client.rpc(
        'replace_generated_shifts',
        params: {
          'p_place': placeId,
          'p_from': from.toUtc().toIso8601String(),
          'p_to': to.toUtc().toIso8601String(),
          'p_shifts': [for (final s in shifts) s.toJson()],
        },
      );
      return const Ok<void>(null);
    } catch (e) {
      return Err<void>(mapError(e));
    }
  }
}
