import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/shift.dart';

abstract interface class ScheduleRemoteDataSource {
  Future<void> saveShift({
    required String shiftId,
    required DateTime start,
    required DateTime end,
    required List<String> guardIds,
  });

  Future<List<dynamic>> deleteShift(String shiftId);

  Future<void> replaceGeneratedShifts({
    required String placeId,
    required DateTime from,
    required DateTime to,
    required List<GeneratedShift> shifts,
    bool overwriteManual = false,
  });
}

class SupabaseScheduleRemoteDataSource implements ScheduleRemoteDataSource {
  SupabaseScheduleRemoteDataSource(this._client);
  final SupabaseClient _client;

  @override
  Future<void> saveShift({
    required String shiftId,
    required DateTime start,
    required DateTime end,
    required List<String> guardIds,
  }) => _client.rpc(
    'save_shift',
    params: {
      'p_shift_id': shiftId,
      'p_start_at': start.toUtc().toIso8601String(),
      'p_end_at': end.toUtc().toIso8601String(),
      'p_guard_ids': guardIds,
    },
  );

  @override
  Future<List<dynamic>> deleteShift(String shiftId) =>
      _client.from('shifts').delete().eq('id', shiftId).select('id');

  @override
  Future<void> replaceGeneratedShifts({
    required String placeId,
    required DateTime from,
    required DateTime to,
    required List<GeneratedShift> shifts,
    bool overwriteManual = false,
  }) => _client.rpc(
    'replace_generated_shifts',
    params: {
      'p_place': placeId,
      'p_from': from.toUtc().toIso8601String(),
      'p_to': to.toUtc().toIso8601String(),
      'p_shifts': [for (final s in shifts) s.toJson()],
      'p_overwrite_manual': overwriteManual,
    },
  );
}
