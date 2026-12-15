import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rond/core/data/app_database.dart';
import 'package:rond/features/sync/data/datasources/snapshot_local_datasource.dart';

Map<String, dynamic> _doc(String syncedAt, {String place = 'north gate'}) => {
  'synced_at': syncedAt,
  'current_user_id': 'u1',
  'app_settings': {'time_zone': 'Africa/Addis_Ababa'},
  'users': [
    {
      'id': 'u1',
      'name': 'daniel tesfaye',
      'phone': '0911',
      'is_general_admin': false,
      'has_smartphone': true,
      'is_active': true,
    },
  ],
  'places': [
    {'id': 'p1', 'name': place},
  ],
  'place_slots': const [],
  'memberships': const [],
  'shifts': const [],
  'shift_guards': const [],
  'announcements': const [],
};

void main() {
  test('SYN-1 an unchanged snapshot only moves the last-synced time', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final local = DriftSnapshotLocalDataSource(db);
    await local.replaceFromJson(_doc('2026-11-26T00:00:00Z'));

    var emissions = 0;
    final sub = db.select(db.users).watch().listen((_) => emissions++);
    await pumpEventQueue();
    final baseline = emissions;

    final at = await local.replaceFromJson(_doc('2026-11-26T01:00:00Z'));
    await pumpEventQueue();

    expect(at, DateTime.utc(2026, 11, 26, 1));
    expect(emissions, baseline, reason: 'tables must not be rewritten');
    final state = await db.select(db.syncStates).getSingle();
    expect(state.lastSyncedAt?.toUtc(), DateTime.utc(2026, 11, 26, 1));

    await sub.cancel();
    await db.close();
  });

  test('SYN-1 a changed snapshot is still written', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final local = DriftSnapshotLocalDataSource(db);
    await local.replaceFromJson(_doc('2026-11-26T00:00:00Z'));
    await local.replaceFromJson(
      _doc('2026-11-26T01:00:00Z', place: 'south gate'),
    );
    final places = await db.select(db.places).get();
    expect(places.single.name, 'south gate');
    await db.close();
  });
}
