import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/data/app_database.dart';
import '../../../core/data/error_mapper.dart';
import '../../../core/result/result.dart';
import '../domain/sync_repository.dart';
import 'snapshot_local_source.dart';

class SyncRepositoryImpl implements SyncRepository {
  SyncRepositoryImpl(this._client, this._local, this._db);
  final SupabaseClient _client;
  final SnapshotLocalSource _local;
  final AppDatabase _db;

  Future<Result<DateTime>>? _inFlight;

  @override
  Future<Result<DateTime>> sync() =>
      _inFlight ??= _run().whenComplete(() => _inFlight = null);

  Future<Result<DateTime>> _run() async {
    try {
      final res = await _client.rpc('get_snapshot');
      final at = await _local.replaceFromJson(
        Map<String, dynamic>.from(res as Map),
      );
      return Ok(at);
    } catch (e) {
      return Err(mapError(e)); // old snapshot stays untouched (SYN-3)
    }
  }

  @override
  Stream<DateTime?> watchLastSynced() => _db
      .select(_db.syncStates)
      .watchSingleOrNull()
      .map((r) => r?.lastSyncedAt?.toUtc());
}
