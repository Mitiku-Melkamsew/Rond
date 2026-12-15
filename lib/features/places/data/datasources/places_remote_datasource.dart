import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/data/pg_codecs.dart';
import '../../domain/entities/slot_draft.dart';

abstract interface class PlacesRemoteDataSource {
  Future<String> createPlace({required String name});

  Future<List<dynamic>> updatePlace({required String id, String? name});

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

  Future<void> replaceSlots({
    required String placeId,
    required List<SlotDraft> slots,
  });
}

class SupabasePlacesRemoteDataSource implements PlacesRemoteDataSource {
  SupabasePlacesRemoteDataSource(this._client);
  final SupabaseClient _client;

  @override
  Future<String> createPlace({required String name}) async {
    final row = await _client
        .from('places')
        .insert({'name': name})
        .select('id')
        .single();
    return row['id'] as String;
  }

  @override
  Future<List<dynamic>> updatePlace({required String id, String? name}) =>
      _client.from('places').update({'name': ?name}).eq('id', id).select('id');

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

  @override
  Future<void> replaceSlots({
    required String placeId,
    required List<SlotDraft> slots,
  }) => _client.rpc(
    'replace_place_slots',
    params: {
      'p_place': placeId,
      'p_slots': [
        for (var i = 0; i < slots.length; i++)
          {
            'id': slots[i].id,
            'start_time': PgCodecs.formatTime(slots[i].startTime),
            'start_day_offset': slots[i].startDayOffset,
            'duration_minutes': slots[i].durationMinutes,
          },
      ],
    },
  );
}
