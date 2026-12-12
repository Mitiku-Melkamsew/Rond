import 'package:drift/drift.dart';

part 'app_database.g.dart'; // generated: dart run build_runner build --delete-conflicting-outputs

// Read-only mirror of the server snapshot (SYN-1) plus local settings.

@DataClassName('UserRow')
class Users extends Table {
  TextColumn get id => text()();
  TextColumn get firstName => text().withDefault(const Constant(''))();
  TextColumn get lastName => text().withDefault(const Constant(''))();
  TextColumn get name => text()();
  TextColumn get phone => text()();
  BoolColumn get isGeneralAdmin => boolean()();
  BoolColumn get hasSmartphone => boolean()();
  BoolColumn get isActive => boolean()();
  DateTimeColumn get unavailableUntil => dateTime().nullable()();
  TextColumn get unavailableReason => text().nullable()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('PlaceRow')
class Places extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('SlotRow')
class PlaceSlots extends Table {
  TextColumn get id => text()();
  TextColumn get placeId => text()();
  IntColumn get position => integer()();
  TextColumn get startTime => text()(); // HH:MM:SS
  IntColumn get startDayOffset => integer()();
  IntColumn get durationMinutes => integer()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('MembershipRow')
class Memberships extends Table {
  TextColumn get id => text()();
  TextColumn get placeId => text()();
  TextColumn get userId => text()();
  BoolColumn get isCoordinator => boolean()();
  BoolColumn get isGuard => boolean()();
  IntColumn get rotationOrder => integer().nullable()();
  TextColumn get fixedSlotId => text().nullable()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('ShiftRow')
class Shifts extends Table {
  TextColumn get id => text()();
  TextColumn get placeId => text()();
  TextColumn get slotId => text().nullable()();
  DateTimeColumn get startAt => dateTime()();
  DateTimeColumn get endAt => dateTime()();
  TextColumn get source => text()(); // generated | manual
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('ShiftGuardRow')
class ShiftGuards extends Table {
  TextColumn get shiftId => text()();
  TextColumn get userId => text()();
  @override
  Set<Column> get primaryKey => {shiftId, userId};
}

@DataClassName('AnnouncementRow')
class Announcements extends Table {
  TextColumn get id => text()();
  TextColumn get placeId => text().nullable()();
  TextColumn get title => text()();
  TextColumn get body => text()();
  DateTimeColumn get createdAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('AppSettingsRow')
class AppSettingsTable extends Table {
  @override
  String get tableName => 'app_settings';
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get timeZone => text()();
  @override
  Set<Column> get primaryKey => {id};
}

/// Single row: when we last synced and which users row is "me" (so login state works offline).
@DataClassName('SyncStateRow')
class SyncStates extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();
  TextColumn get currentUserId => text().nullable()();
  @override
  Set<Column> get primaryKey => {id};
}

/// Local only, never synced (ALM-4): alarm & time display preferences of this phone.
@DataClassName('AlarmSettingsRow')
class AlarmSettings extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  IntColumn get leadMinutes => integer().withDefault(const Constant(10))();
  TextColumn get disabledShiftIds =>
      text().withDefault(const Constant('[]'))(); // JSON list
  BoolColumn get useEthiopianClock =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get useEthiopianCalendar =>
      boolean().withDefault(const Constant(true))();
  TextColumn get themeMode => text().withDefault(const Constant('system'))();
  IntColumn get snoozeMinutes => integer().withDefault(const Constant(5))();
  TextColumn get ringtoneKey => text().withDefault(const Constant('beacon'))();
  TextColumn get ringtoneName => text().withDefault(const Constant('Beacon'))();
  TextColumn get ringtoneUri => text().nullable()();
  @override
  Set<Column> get primaryKey => {id};
}

/// Local snapshot diff log: tracks shifts moved, added, or removed for the current guard.
@DataClassName('ShiftChangeRow')
class ShiftChanges extends Table {
  TextColumn get id => text()();
  TextColumn get shiftId => text()();
  TextColumn get placeId => text()();
  TextColumn get placeName => text()();
  TextColumn get kind => text()(); // 'changed' | 'removed' | 'added'
  DateTimeColumn get oldStartAt => dateTime().nullable()();
  DateTimeColumn get oldEndAt => dateTime().nullable()();
  DateTimeColumn get newStartAt => dateTime().nullable()();
  DateTimeColumn get newEndAt => dateTime().nullable()();
  DateTimeColumn get detectedAt => dateTime()();
  BoolColumn get seen => boolean().withDefault(const Constant(false))();

  /// True when this change touches one of the signed-in guard's own shifts.
  BoolColumn get forMe => boolean().withDefault(const Constant(false))();
  @override
  Set<Column> get primaryKey => {id};
}

/// Queued guard availability update recorded while offline, flushed on next sync.
@DataClassName('PendingAvailabilityRow')
class PendingAvailabilities extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  BoolColumn get isUnavailable => boolean()();
  DateTimeColumn get untilDate => dateTime().nullable()();
  TextColumn get reason => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    Users,
    Places,
    PlaceSlots,
    Memberships,
    Shifts,
    ShiftGuards,
    Announcements,
    AppSettingsTable,
    SyncStates,
    AlarmSettings,
    ShiftChanges,
    PendingAvailabilities,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 9;

  Future<bool> _tableExists(String tableName) async {
    final row = await customSelect(
      "SELECT 1 AS found FROM sqlite_master WHERE type = 'table' AND name = ?",
      variables: [Variable.withString(tableName)],
    ).getSingleOrNull();
    return row != null;
  }

  Future<void> _createPerformanceIndexes() async {
    final indexes = <String, String>{
      'place_slots':
          'CREATE INDEX IF NOT EXISTS idx_place_slots_place_position ON place_slots(place_id, position)',
      'memberships':
          'CREATE INDEX IF NOT EXISTS idx_memberships_user ON memberships(user_id)',
      'shifts':
          'CREATE INDEX IF NOT EXISTS idx_shifts_place_start ON shifts(place_id, start_at)',
      'announcements':
          'CREATE INDEX IF NOT EXISTS idx_announcements_place_created ON announcements(place_id, created_at)',
      'shift_changes':
          'CREATE INDEX IF NOT EXISTS idx_shift_changes_detected_seen ON shift_changes(detected_at, seen)',
    };
    for (final entry in indexes.entries) {
      if (await _tableExists(entry.key)) {
        await customStatement(entry.value);
      }
    }
    if (await _tableExists('memberships')) {
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_memberships_place_user ON memberships(place_id, user_id)',
      );
    }
    if (await _tableExists('shifts')) {
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_shifts_start_end ON shifts(start_at, end_at)',
      );
    }
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createPerformanceIndexes();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(users, users.firstName);
        await m.addColumn(users, users.lastName);
      }
      if (from < 3) {
        await m.addColumn(alarmSettings, alarmSettings.useEthiopianClock);
        await m.addColumn(alarmSettings, alarmSettings.useEthiopianCalendar);
      }
      if (from < 4) {
        // Rebuild snapshot tables that dropped obsolete NOT NULL columns
        // (places.guards_per_slot, places.rotation_anchor_date, shifts.night_date)
        // so inserts on phones upgraded from v2/v3 never violate old constraints.
        await m.alterTable(TableMigration(places));
        await m.alterTable(TableMigration(shifts));
      }
      if (from < 5) {
        await m.addColumn(alarmSettings, alarmSettings.themeMode);
      }
      if (from < 6) {
        await m.addColumn(users, users.unavailableUntil);
        await m.addColumn(users, users.unavailableReason);
        await m.addColumn(alarmSettings, alarmSettings.snoozeMinutes);
        await m.addColumn(alarmSettings, alarmSettings.ringtoneKey);
        await m.addColumn(alarmSettings, alarmSettings.ringtoneName);
        await m.addColumn(alarmSettings, alarmSettings.ringtoneUri);
        await m.createTable(shiftChanges);
        await m.createTable(pendingAvailabilities);
      }
      if (from < 7) {
        await customStatement('DROP TABLE IF EXISTS offline_alarm_overrides');
      }
      if (from >= 6 && from < 8) {
        await m.addColumn(shiftChanges, shiftChanges.forMe);
      }
      if (from < 9) {
        await _createPerformanceIndexes();
      }
    },
  );

  /// AUTH-6: logout clears the snapshot (alarm settings stay, they belong to the phone).
  Future<void> clearSnapshot() => transaction(() async {
    await delete(pendingAvailabilities).go();
    await delete(shiftChanges).go();
    await delete(shiftGuards).go();
    await delete(shifts).go();
    await delete(memberships).go();
    await delete(announcements).go();
    await delete(placeSlots).go();
    await delete(places).go();
    await delete(users).go();
    await delete(appSettingsTable).go();
    await delete(syncStates).go();
  });
}
