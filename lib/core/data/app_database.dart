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
  @override
  Set<Column> get primaryKey => {id};
}

/// Local temporary offline alarms or shift time overrides, cleared on next sync unless kept.
@DataClassName('OfflineAlarmOverrideRow')
class OfflineAlarmOverrides extends Table {
  TextColumn get id => text()();
  TextColumn get shiftId => text().nullable()();
  TextColumn get placeName => text()();
  DateTimeColumn get startAt => dateTime()();
  DateTimeColumn get endAt => dateTime().nullable()();
  BoolColumn get clearOnSync => boolean().withDefault(const Constant(true))();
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
    OfflineAlarmOverrides,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(users, users.firstName);
        await m.addColumn(users, users.lastName);
      }
      if (from < 3) {
        await m.addColumn(alarmSettings, alarmSettings.useEthiopianClock);
        await m.addColumn(alarmSettings, alarmSettings.useEthiopianCalendar);
        await m.createTable(offlineAlarmOverrides);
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
    },
  );

  /// AUTH-6: logout clears the snapshot (alarm settings stay, they belong to the phone).
  Future<void> clearSnapshot() => transaction(() async {
    await delete(offlineAlarmOverrides).go();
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
