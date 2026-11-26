import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/data/pg_codecs.dart';

abstract interface class PlacesRemoteDataSource {
  Future<String> createPlace({
    required String name,
    required int guardsPerSlot,
    required DateTime anchorDate,
  });

  Future<List<dynamic>> updatePlace({
    required String id,
    String? name,
    int? guardsPerSlot,
    DateTime? anchorDate,
  });

  Future<List<dynamic>> deletePlace(String id);

  Future<void> addSlot({
    required String placeId,
    required int position,
    required Duration startTime,
    required int startDayOffset,
    required int durationMinutes,
  });

  Future<List<dynamic>> updateSlot({
    required String id,
    required Duration startTime,
    required int startDayOffset,
    required int durationMinutes,
  });

  Future<List<dynamic>> deleteSlot(String id);

  Future<void> reorderSlots(String placeId, List<String> slotIds);
}

class SupabasePlacesRemoteDataSource implements PlacesRemoteDataSource {
  SupabasePlacesRemoteDataSource(this._client);
  final SupabaseClient _client;

  @override
  Future<String> createPlace({
    required String name,
    required int guardsPerSlot,
    required DateTime anchorDate,
  }) async {
    final row = await _client
        .from('places')
        .insert({
          'name': name,
          'guards_per_slot': guardsPerSlot,
          'rotation_anchor_date': PgCodecs.formatDate(anchorDate),
        })
        .select('id')
        .single();
    return row['id'] as String;
  }

  @override
  Future<List<dynamic>> updatePlace({
    required String id,
    String? name,
    int? guardsPerSlot,
    DateTime? anchorDate,
  }) => _client
      .from('places')
      .update({
        'name': ?name,
        'guards_per_slot': ?guardsPerSlot,
        if (anchorDate != null)
          'rotation_anchor_date': PgCodecs.formatDate(anchorDate),
      })
      .eq('id', id)
      .select('id');

  @override
  Future<List<dynamic>> deletePlace(String id) =>
      _client.from('places').delete().eq('id', id).select('id');

  @override
  Future<void> addSlot({
    required String placeId,
    required int position,
    required Duration startTime,
    required int startDayOffset,
    required int durationMinutes,
  }) => _client.from('place_slots').insert({
    'place_id': placeId,
    'position': position,
    'start_time': PgCodecs.formatTime(startTime),
    'start_day_offset': startDayOffset,
    'duration_minutes': durationMinutes,
  });

  @override
  Future<List<dynamic>> updateSlot({
    required String id,
    required Duration startTime,
    required int startDayOffset,
    required int durationMinutes,
  }) => _client
      .from('place_slots')
      .update({
        'start_time': PgCodecs.formatTime(startTime),
        'start_day_offset': startDayOffset,
        'duration_minutes': durationMinutes,
      })
      .eq('id', id)
      .select('id');

  @override
  Future<List<dynamic>> deleteSlot(String id) =>
      _client.from('place_slots').delete().eq('id', id).select('id');

  @override
  Future<void> reorderSlots(String placeId, List<String> slotIds) =>
      _client.rpc(
        'reorder_place_slots',
        params: {'p_place': placeId, 'p_slot_ids': slotIds},
      );
}
