import 'package:supabase_flutter/supabase_flutter.dart';

abstract interface class SettingsRemoteDataSource {
  Future<List<dynamic>> updateTimeZone(String zoneName);
}

class SupabaseSettingsRemoteDataSource implements SettingsRemoteDataSource {
  SupabaseSettingsRemoteDataSource(this._client);
  final SupabaseClient _client;

  @override
  Future<List<dynamic>> updateTimeZone(String zoneName) async {
    final rows = await _client
        .from('app_settings')
        .update({'time_zone': zoneName})
        .eq('id', true)
        .select('id');
    return rows;
  }
}
