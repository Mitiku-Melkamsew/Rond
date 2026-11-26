import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rond/core/data/app_database.dart';

void main() {
  test(
    'AppDatabase schemaVersion is 2 and migrates v1 database adding first_name/last_name',
    () async {
      final dir = await Directory.systemTemp.createTemp('rond_db_test_');
      final dbFile = File('${dir.path}/test.sqlite');

      // Seed a v1 database using raw SQLite without first_name/last_name.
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
            PRAGMA user_version = 1;
          ''');
        },
      );
      final db = AppDatabase(v1);
      expect(db.schemaVersion, 2);
      expect(db.appSettingsTable.actualTableName, 'app_settings');

      final rows = await db.select(db.users).get();
      expect(rows.single.firstName, '');
      expect(rows.single.lastName, '');
      await db.close();
      await dir.delete(recursive: true);
    },
  );
}
