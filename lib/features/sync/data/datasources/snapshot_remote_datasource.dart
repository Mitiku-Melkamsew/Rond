import 'package:supabase_flutter/supabase_flutter.dart';

abstract interface class SnapshotRemoteDataSource {
  Future<Map<String, dynamic>> fetchSnapshot();
}

class SupabaseSnapshotRemoteDataSource implements SnapshotRemoteDataSource {
  SupabaseSnapshotRemoteDataSource(this._client);
  final SupabaseClient _client;

  @override
  Future<Map<String, dynamic>> fetchSnapshot() async {
    final res = await _client.rpc('get_snapshot');
    return Map<String, dynamic>.from(res as Map);
  }
}
