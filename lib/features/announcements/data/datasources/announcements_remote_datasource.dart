import 'package:supabase_flutter/supabase_flutter.dart';

abstract interface class AnnouncementsRemoteDataSource {
  Future<void> create({
    String? placeId,
    required String title,
    required String body,
    required String createdBy,
  });

  Future<List<dynamic>> update({
    required String id,
    required String title,
    required String body,
  });

  Future<List<dynamic>> delete(String id);
}

class SupabaseAnnouncementsRemoteDataSource
    implements AnnouncementsRemoteDataSource {
  SupabaseAnnouncementsRemoteDataSource(this._client);
  final SupabaseClient _client;

  @override
  Future<void> create({
    String? placeId,
    required String title,
    required String body,
    required String createdBy,
  }) => _client.from('announcements').insert({
    'place_id': placeId,
    'title': title,
    'body': body,
    'created_by': createdBy,
  });

  @override
  Future<List<dynamic>> update({
    required String id,
    required String title,
    required String body,
  }) => _client
      .from('announcements')
      .update({'title': title, 'body': body})
      .eq('id', id)
      .select('id');

  @override
  Future<List<dynamic>> delete(String id) =>
      _client.from('announcements').delete().eq('id', id).select('id');
}
