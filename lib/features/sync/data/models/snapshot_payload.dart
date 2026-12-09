import 'package:drift/drift.dart';

import '../../../../core/config/env.dart';
import '../../../../core/data/app_database.dart';
import '../../../../core/text/name_casing.dart';

/// Parses the JSON document returned by `get_snapshot()` into Drift companions.
class SnapshotPayload {
  SnapshotPayload._({
    required this.syncedAt,
    required this.currentUserId,
    required this.timeZone,
    required this.users,
    required this.places,
    required this.placeSlots,
    required this.memberships,
    required this.shifts,
    required this.shiftGuards,
    required this.announcements,
  });

  factory SnapshotPayload.fromJson(Map<String, dynamic> j) {
    final syncedAt = _ts(j['synced_at']);
    final settings = j['app_settings'] as Map<String, dynamic>?;
    final zone = (settings?['time_zone'] as String?) ?? Env.defaultTimeZone;

    return SnapshotPayload._(
      syncedAt: syncedAt,
      currentUserId: j['current_user_id'] as String?,
      timeZone: zone,
      users: [for (final r in _rows(j, 'users')) _user(r)],
      places: [for (final r in _rows(j, 'places')) _place(r)],
      placeSlots: [for (final r in _rows(j, 'place_slots')) _slot(r)],
      memberships: [for (final r in _rows(j, 'memberships')) _membership(r)],
      shifts: [for (final r in _rows(j, 'shifts')) _shift(r)],
      shiftGuards: [for (final r in _rows(j, 'shift_guards')) _shiftGuard(r)],
      announcements: [
        for (final r in _rows(j, 'announcements')) _announcement(r),
      ],
    );
  }

  final DateTime syncedAt;
  final String? currentUserId;
  final String timeZone;
  final List<UsersCompanion> users;
  final List<PlacesCompanion> places;
  final List<PlaceSlotsCompanion> placeSlots;
  final List<MembershipsCompanion> memberships;
  final List<ShiftsCompanion> shifts;
  final List<ShiftGuardsCompanion> shiftGuards;
  final List<AnnouncementsCompanion> announcements;

  static List<Map<String, dynamic>> _rows(Map<String, dynamic> j, String key) =>
      ((j[key] as List?) ?? const []).cast<Map<String, dynamic>>();

  static DateTime _ts(Object? v) => DateTime.parse(v as String).toUtc();

  static UsersCompanion _user(Map<String, dynamic> r) {
    final rawName = r['name'] as String? ?? '';
    final split = NameCasing.splitName(rawName);
    final f = NameCasing.normalizeForDb(
      (r['first_name'] as String?) ?? split.firstName,
    );
    final l = NameCasing.normalizeForDb(
      (r['last_name'] as String?) ?? split.lastName,
    );
    final joined = NameCasing.joinForDb(f, l);
    return UsersCompanion.insert(
      id: r['id'] as String,
      firstName: Value(f),
      lastName: Value(l),
      name: joined.isNotEmpty ? joined : NameCasing.normalizeForDb(rawName),
      phone: r['phone'] as String,
      isGeneralAdmin: r['is_general_admin'] as bool,
      hasSmartphone: r['has_smartphone'] as bool,
      isActive: r['is_active'] as bool,
      unavailableUntil: Value(
        r['unavailable_until'] == null
            ? null
            : _ts(r['unavailable_until']),
      ),
      unavailableReason: Value(r['unavailable_reason'] as String?),
    );
  }

  static PlacesCompanion _place(Map<String, dynamic> r) =>
      PlacesCompanion.insert(id: r['id'] as String, name: r['name'] as String);

  static PlaceSlotsCompanion _slot(Map<String, dynamic> r) =>
      PlaceSlotsCompanion.insert(
        id: r['id'] as String,
        placeId: r['place_id'] as String,
        position: r['position'] as int,
        startTime: r['start_time'] as String,
        startDayOffset: r['start_day_offset'] as int,
        durationMinutes: r['duration_minutes'] as int,
      );

  static MembershipsCompanion _membership(Map<String, dynamic> r) =>
      MembershipsCompanion.insert(
        id: r['id'] as String,
        placeId: r['place_id'] as String,
        userId: r['user_id'] as String,
        isCoordinator: r['is_coordinator'] as bool,
        isGuard: r['is_guard'] as bool,
        rotationOrder: Value(r['rotation_order'] as int?),
        fixedSlotId: Value(r['fixed_slot_id'] as String?),
      );

  static ShiftsCompanion _shift(Map<String, dynamic> r) =>
      ShiftsCompanion.insert(
        id: r['id'] as String,
        placeId: r['place_id'] as String,
        slotId: Value(r['slot_id'] as String?),
        startAt: _ts(r['start_at']),
        endAt: _ts(r['end_at']),
        source: r['source'] as String,
      );

  static ShiftGuardsCompanion _shiftGuard(Map<String, dynamic> r) =>
      ShiftGuardsCompanion.insert(
        shiftId: r['shift_id'] as String,
        userId: r['user_id'] as String,
      );

  static AnnouncementsCompanion _announcement(Map<String, dynamic> r) =>
      AnnouncementsCompanion.insert(
        id: r['id'] as String,
        placeId: Value(r['place_id'] as String?),
        title: r['title'] as String,
        body: r['body'] as String,
        createdAt: _ts(r['created_at']),
      );
}
