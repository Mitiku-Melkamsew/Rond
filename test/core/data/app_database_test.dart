import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rond/core/data/app_database.dart';
import 'package:rond/features/sync/data/datasources/snapshot_local_datasource.dart';

void main() {
  test(
    'SYN-1 AppDatabase schemaVersion is 9 and migrates v1/v2 database cleanly',
    () async {
      final dir = await Directory.systemTemp.createTemp('rond_db_test_');
      final dbFile = File('${dir.path}/test.sqlite');

      // Seed a v1 database matching legacy tables with obsolete columns.
      final v1 = NativeDatabase(
        dbFile,
        setup: (raw) {
          raw.execute('''
            CREATE TABLE users (
              id TEXT NOT NULL PRIMARY KEY,
              name TEXT NOT NULL,
              phone TEXT NOT NULL,
              is_general_admin INTEGER NOT NULL,
              has_smartphone INTEGER NOT NULL,
              is_active INTEGER NOT NULL
            );
            INSERT INTO users (id, name, phone, is_general_admin, has_smartphone, is_active)
            VALUES ('u1', 'daniel tesfaye', '0911', 0, 1, 1);
            CREATE TABLE places (
              id TEXT NOT NULL PRIMARY KEY,
              name TEXT NOT NULL,
              guards_per_slot INTEGER NOT NULL,
              rotation_anchor_date TEXT NOT NULL
            );
            INSERT INTO places (id, name, guards_per_slot, rotation_anchor_date)
            VALUES ('p1', 'north gate', 1, '2026-11-01');
            CREATE TABLE shifts (
              id TEXT NOT NULL PRIMARY KEY,
              place_id TEXT NOT NULL,
              slot_id TEXT,
              night_date TEXT NOT NULL,
              start_at INTEGER NOT NULL,
              end_at INTEGER NOT NULL,
              source TEXT NOT NULL
            );
            CREATE TABLE alarm_settings (
              id INTEGER NOT NULL PRIMARY KEY,
              enabled INTEGER NOT NULL,
              lead_minutes INTEGER NOT NULL,
              disabled_shift_ids TEXT NOT NULL
            );
            INSERT INTO alarm_settings (id, enabled, lead_minutes, disabled_shift_ids)
            VALUES (1, 1, 10, '[]');
            PRAGMA user_version = 1;
          ''');
        },
      );
      final db = AppDatabase(v1);
      expect(db.schemaVersion, 9);
      expect(db.appSettingsTable.actualTableName, 'app_settings');

      final rows = await db.select(db.users).get();
      expect(rows.single.firstName, '');
      expect(rows.single.lastName, '');
      final alarm = await db.select(db.alarmSettings).getSingle();
      expect(alarm.useEthiopianClock, isTrue);
      expect(alarm.useEthiopianCalendar, isTrue);
      expect(alarm.themeMode, 'system');
      expect(alarm.snoozeMinutes, 5);
      expect(alarm.ringtoneKey, 'beacon');
      expect(alarm.ringtoneName, 'Beacon');
      expect(await db.select(db.shiftChanges).get(), isEmpty);
      expect(await db.select(db.pendingAvailabilities).get(), isEmpty);
      expect((await db.select(db.places).get()).single.name, 'north gate');
      await db.close();
      await dir.delete(recursive: true);
    },
  );

  test(
    'SYN-1 AppDatabase v3->v4 drops legacy NOT NULL columns so snapshot sync inserts succeed',
    () async {
      final dir = await Directory.systemTemp.createTemp('rond_db_v3_test_');
      final dbFile = File('${dir.path}/v3.sqlite');

      // Reproduce a device already at user_version = 3 whose places/shifts
      // tables still carry legacy NOT NULL columns from v2.
      final brokenV3 = NativeDatabase(
        dbFile,
        setup: (raw) {
          raw.execute('''
            CREATE TABLE users (
              id TEXT NOT NULL PRIMARY KEY,
              first_name TEXT NOT NULL DEFAULT '',
              last_name TEXT NOT NULL DEFAULT '',
              name TEXT NOT NULL,
              phone TEXT NOT NULL, 
              is_general_admin INTEGER NOT NULL,
              has_smartphone INTEGER NOT NULL,
              is_active INTEGER NOT NULL
            );
            CREATE TABLE places (
              id TEXT NOT NULL PRIMARY KEY,
              name TEXT NOT NULL,
              guards_per_slot INTEGER NOT NULL,
              rotation_anchor_date TEXT NOT NULL
            );
            CREATE TABLE place_slots (
              id TEXT NOT NULL PRIMARY KEY,
              place_id TEXT NOT NULL,
              position INTEGER NOT NULL,
              start_time TEXT NOT NULL,
              start_day_offset INTEGER NOT NULL,
              duration_minutes INTEGER NOT NULL
            );
            CREATE TABLE memberships (
              id TEXT NOT NULL PRIMARY KEY,
              place_id TEXT NOT NULL,
              user_id TEXT NOT NULL,
              is_coordinator INTEGER NOT NULL,
              is_guard INTEGER NOT NULL,
              rotation_order INTEGER,
              fixed_slot_id TEXT
            );
            CREATE TABLE shifts (
              id TEXT NOT NULL PRIMARY KEY,
              place_id TEXT NOT NULL,
              slot_id TEXT,
              night_date TEXT NOT NULL,
              start_at INTEGER NOT NULL,
              end_at INTEGER NOT NULL,
              source TEXT NOT NULL
            );
            CREATE TABLE shift_guards (
              shift_id TEXT NOT NULL,
              user_id TEXT NOT NULL,
              PRIMARY KEY (shift_id, user_id)
            );
            CREATE TABLE announcements (
              id TEXT NOT NULL PRIMARY KEY,
              place_id TEXT,
              title TEXT NOT NULL,
              body TEXT NOT NULL,
              created_at INTEGER NOT NULL
            );
            CREATE TABLE app_settings (
              id INTEGER NOT NULL PRIMARY KEY,
              time_zone TEXT NOT NULL
            );
            CREATE TABLE sync_states (
              id INTEGER NOT NULL PRIMARY KEY,
              last_synced_at INTEGER,
              current_user_id TEXT
            );
            CREATE TABLE alarm_settings (
              id INTEGER NOT NULL PRIMARY KEY,
              enabled INTEGER NOT NULL,
              lead_minutes INTEGER NOT NULL,
              disabled_shift_ids TEXT NOT NULL,
              use_ethiopian_clock INTEGER NOT NULL DEFAULT 1,
              use_ethiopian_calendar INTEGER NOT NULL DEFAULT 1
            );
            CREATE TABLE offline_alarm_overrides (
              id TEXT NOT NULL PRIMARY KEY,
              shift_id TEXT,
              place_name TEXT NOT NULL,
              start_at INTEGER NOT NULL,
              end_at INTEGER,
              clear_on_sync INTEGER NOT NULL DEFAULT 1
            );
            PRAGMA user_version = 3;
          ''');
        },
      );
      final db = AppDatabase(brokenV3);
      final local = DriftSnapshotLocalDataSource(db);
      final syncedAt = await local.replaceFromJson({
        'synced_at': '2026-12-02T10:00:00Z',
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
          {'id': 'p1', 'name': 'north gate'},
        ],
        'place_slots': const [],
        'memberships': const [],
        'shifts': [
          {
            'id': 'sh1',
            'place_id': 'p1',
            'slot_id': null,
            'start_at': '2026-12-02T18:00:00Z',
            'end_at': '2026-12-03T00:00:00Z',
            'source': 'manual',
          },
        ],
        'shift_guards': const [],
        'announcements': const [],
      });
      expect(syncedAt, DateTime.utc(2026, 12, 2, 10));
      expect((await db.select(db.places).get()).single.name, 'north gate');
      expect((await db.select(db.shifts).get()).single.id, 'sh1');
      await db.close();
      await dir.delete(recursive: true);
    },
  );
}
