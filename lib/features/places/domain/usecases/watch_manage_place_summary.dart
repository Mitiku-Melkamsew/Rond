import '../../../../core/clock/clock.dart';
import '../../../../core/util/combine_latest.dart';
import '../../../members/domain/entities/app_user.dart';
import '../../../members/domain/entities/membership.dart';
import '../../../members/domain/repositories/members_repository.dart';
import '../../../schedule/domain/entities/night_view.dart';
import '../../../schedule/domain/entities/shift.dart';
import '../../../schedule/domain/repositories/schedule_repository.dart';
import '../entities/manage_place_summary.dart';
import '../entities/place.dart';
import '../entities/slot.dart';
import '../repositories/places_repository.dart';

/// Computes the management hub summary (guard count, coordinators, slots,
/// generation status, and 30-day uncovered gap count) cleanly in domain.
class WatchManagePlaceSummary {
  WatchManagePlaceSummary(
    this._places,
    this._members,
    this._schedule,
    this._nightViewBuilder,
    this._clock,
  );

  final PlacesRepository _places;
  final MembersRepository _members;
  final ScheduleRepository _schedule;
  final NightViewBuilder _nightViewBuilder;
  final Clock _clock;

  Stream<ManagePlaceSummary?> call(String placeId) =>
      combineLatest<ManagePlaceSummary?>(
        [
          _places.watchPlaces(),
          _places.watchSlots(placeId),
          _members.watchUsers(),
          _members.watchMemberships(),
          _schedule.watchShifts(),
        ],
        (v) {
          final place = (v[0] as List<Place>)
              .where((p) => p.id == placeId)
              .firstOrNull;
          if (place == null) return null;
          final slots = [...(v[1] as List<Slot>)]
            ..sort((a, b) => a.position.compareTo(b.position));
          final usersList = v[2] as List<AppUser>;
          final users = {for (final u in usersList) u.id: u};
          final placeMembers = (v[3] as List<Membership>)
              .where((m) => m.placeId == placeId)
              .toList();
          final placeShifts = (v[4] as List<Shift>)
              .where((s) => s.placeId == placeId)
              .toList();

          final guardCount = placeMembers
              .where((m) => m.isGuard && (users[m.userId]?.isActive ?? false))
              .length;
          final coordinators = [
            for (final m in placeMembers)
              if (m.isCoordinator && users[m.userId] != null)
                users[m.userId]!.displayName,
          ];

          final now = _clock.now();
          final baseNight = _nightViewBuilder.activeOrUpcomingNight(now, slots);
          var uncoveredCount = 0;
          var generatedAny = false;
          if (slots.isNotEmpty) {
            for (var i = 0; i < 30; i++) {
              final n = DateTime.utc(
                baseNight.year,
                baseNight.month,
                baseNight.day + i,
              );
              final nv = _nightViewBuilder.build(
                night: n,
                slots: slots,
                shifts: placeShifts,
                users: usersList,
              );
              if (nv.shifts.isEmpty) continue;
              generatedAny = true;
              for (final g in nv.uncovered) {
                if (g.end.isAfter(now)) uncoveredCount++;
              }
            }
          }

          return ManagePlaceSummary(
            place: place,
            slots: slots,
            guardCount: guardCount,
            coordinators: coordinators,
            generatedAny: generatedAny,
            uncoveredCount: uncoveredCount,
          );
        },
      );
}
