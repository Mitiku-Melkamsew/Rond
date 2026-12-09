import '../../../../core/clock/clock.dart';
import '../../../../core/util/combine_latest.dart';
import '../../../alarms/domain/entities/alarm_settings_data.dart';
import '../../../alarms/domain/entities/my_shift.dart';
import '../../../alarms/domain/repositories/alarm_settings_repository.dart';
import '../../../auth/domain/entities/current_user.dart';
import '../../../auth/domain/repositories/auth_repository.dart';
import '../../../members/domain/entities/app_user.dart';
import '../../../members/domain/entities/membership.dart';
import '../../../members/domain/repositories/members_repository.dart';
import '../../../schedule/domain/entities/night_view.dart';
import '../../../schedule/domain/entities/shift.dart';
import '../../../schedule/domain/repositories/schedule_repository.dart';
import '../entities/guard_home_data.dart';
import '../entities/place.dart';
import '../entities/slot.dart';
import '../repositories/places_repository.dart';

/// DUT-1: Guard home summary showing upcoming shifts, today's companions,
/// and guards working the same watch at other places for today/tonight only.
class WatchGuardHome {
  WatchGuardHome(
    this._auth,
    this._schedule,
    this._places,
    this._members,
    this._settings,
    this._nights,
    this._clock,
  );

  final AuthRepository _auth;
  final ScheduleRepository _schedule;
  final PlacesRepository _places;
  final MembersRepository _members;
  final AlarmSettingsRepository _settings;
  final NightViewBuilder _nights;
  final Clock _clock;

  Stream<GuardHomeData> call() => combineLatest<GuardHomeData>(
    [
      _auth.watchCurrentUser(),
      _schedule.watchShifts(),
      _places.watchPlaces(),
      _places.watchAllSlots(),
      _members.watchUsers(),
      _settings.watch(),
      ticks(const Duration(minutes: 1)),
      _members.watchMemberships(),
    ],
    (v) {
      final me = v[0] as CurrentUser?;
      if (me == null) {
        return const GuardHomeData(
          todayShift: null,
          todayCompanions: [],
          otherPlacesSameShiftToday: [],
          upcomingShifts: [],
        );
      }
      final now = _clock.now();
      final allShifts = v[1] as List<Shift>;
      final places = v[2] as List<Place>;
      final slots = v[3] as List<Slot>;
      final users = {for (final u in v[4] as List<AppUser>) u.id: u};
      final settings = v[5] as AlarmSettingsData;
      final memberships = v[7] as List<Membership>;
      final placeNames = {for (final p in places) p.id: p.displayName};

      List<AppUser> companionsOf(Shift s) => [
        for (final id in s.guardIds)
          if (id != me.id && users[id] != null) users[id]!,
      ];

      final upcoming = [
        for (final s in allShifts)
          if (s.guardIds.contains(me.id) && s.end.isAfter(now))
            MyShift(
              s,
              placeNames[s.placeId] ?? '',
              !settings.disabledShiftIds.contains(s.id),
              companions: companionsOf(s),
            ),
      ]..sort((a, b) => a.shift.start.compareTo(b.shift.start));

      DateTime shiftNight(Shift s) => _nights.nightOf(s.start);
      final targetNight = _nights.activeOrUpcomingNight(now, slots);

      final onDutyNow = upcoming
          .where((m) => !m.shift.start.isAfter(now))
          .firstOrNull;
      final tonight = upcoming
          .where((m) => shiftNight(m.shift) == targetNight)
          .firstOrNull;
      // DUT-1: the hero always answers "when do I work next?" — on duty now,
      // otherwise tonight, otherwise the next upcoming watch.
      final todayMatch = onDutyNow ?? tonight ?? upcoming.firstOrNull;

      final isToday =
          todayMatch != null &&
          (onDutyNow != null || shiftNight(todayMatch.shift) == targetNight);
      final todayShiftNight = isToday ? shiftNight(todayMatch.shift) : null;

      final otherGroups = <OtherPlaceShiftGroup>[];
      if (todayMatch != null && todayShiftNight != null) {
        final mine = todayMatch.shift;
        for (final s in allShifts) {
          if (s.placeId == mine.placeId) continue;
          if (shiftNight(s) != todayShiftNight) continue;
          if (!(s.start.isBefore(mine.end) && s.end.isAfter(mine.start))) {
            continue;
          }
          final guards = [
            for (final id in s.guardIds)
              if (users[id] != null) users[id]!,
          ];
          if (guards.isEmpty) continue;
          otherGroups.add(
            OtherPlaceShiftGroup(
              placeId: s.placeId,
              placeName: placeNames[s.placeId] ?? '',
              shift: s,
              guards: guards,
            ),
          );
        }
        otherGroups.sort((a, b) {
          final cmp = a.placeName.compareTo(b.placeName);
          return cmp != 0 ? cmp : a.shift.start.compareTo(b.shift.start);
        });
      }

      AppUser? coordinator;
      final focusPlaceId =
          todayMatch?.shift.placeId ??
          memberships.where((m) => m.userId == me.id).firstOrNull?.placeId;
      if (focusPlaceId != null) {
        for (final m in memberships) {
          if (m.placeId == focusPlaceId && m.isCoordinator) {
            final u = users[m.userId];
            if (u != null) {
              coordinator = u;
              break;
            }
          }
        }
      }
      coordinator ??= memberships
          .where((m) => m.isCoordinator)
          .map((m) => users[m.userId])
          .nonNulls
          .firstOrNull;

      Shift? nextShiftAfterMine;
      List<AppUser> nextGuardsAfterMine = const [];
      if (todayMatch != null && todayShiftNight != null) {
        final afterMine = [
          for (final s in allShifts)
            if (s.placeId == todayMatch.shift.placeId &&
                s.id != todayMatch.shift.id &&
                shiftNight(s) == todayShiftNight &&
                !s.start.isBefore(todayMatch.shift.end))
              s,
        ]..sort((a, b) => a.start.compareTo(b.start));
        if (afterMine.isNotEmpty) {
          final relief = afterMine.first;
          nextShiftAfterMine = relief;
          nextGuardsAfterMine = [
            for (final id in relief.guardIds)
              if (users[id] != null) users[id]!,
          ];
        }
      }

      return GuardHomeData(
        todayShift: todayMatch,
        todayCompanions: todayMatch?.companions ?? const [],
        otherPlacesSameShiftToday: otherGroups,
        upcomingShifts: upcoming,
        alarmsEnabled: settings.enabled,
        coordinator: coordinator,
        nextShift: nextShiftAfterMine,
        nextGuards: nextGuardsAfterMine,
        hasWatchTonight: todayMatch != null && isToday,
        isLastShiftTonight:
            todayMatch != null && isToday && nextShiftAfterMine == null,
      );
    },
  );
}
