import '../../../../core/clock/clock.dart';
import '../../../../core/util/combine_latest.dart';
import '../../../members/domain/entities/app_user.dart';
import '../../../members/domain/entities/membership.dart';
import '../../../members/domain/repositories/members_repository.dart';
import '../../../schedule/domain/entities/night_view.dart';
import '../../../schedule/domain/entities/shift.dart';
import '../../../schedule/domain/repositories/schedule_repository.dart';
import '../entities/place.dart';
import '../entities/place_admin_item.dart';
import '../entities/slot.dart';
import '../repositories/places_repository.dart';

/// PLC-1, PLC-3, SHF-7: every place with the facts the Manage dashboard needs:
/// guards, coordinators, rotation size, generation status and 30-day gaps.
class WatchPlaceAdminItems {
  WatchPlaceAdminItems(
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

  Stream<List<PlaceAdminItem>> call() => combineLatest<List<PlaceAdminItem>>(
    [
      _places.watchPlaces(),
      _places.watchAllSlots(),
      _members.watchUsers(),
      _members.watchMemberships(),
      _schedule.watchShifts(),
    ],
    (v) {
      final slots = v[1] as List<Slot>;
      final usersList = v[2] as List<AppUser>;
      final users = {for (final u in usersList) u.id: u};
      final ms = v[3] as List<Membership>;
      final shifts = v[4] as List<Shift>;
      final now = _clock.now();

      return [
        for (final p in v[0] as List<Place>)
          () {
            final placeSlots = slots.where((s) => s.placeId == p.id).toList()
              ..sort((a, b) => a.position.compareTo(b.position));
            final placeMembers = ms.where((m) => m.placeId == p.id).toList();
            final placeShifts = shifts.where((s) => s.placeId == p.id).toList();
            final guardCount = placeMembers
                .where((m) => m.isGuard && (users[m.userId]?.isActive ?? false))
                .length;
            final coordinators = [
              for (final m in placeMembers)
                if (m.isCoordinator && users[m.userId] != null)
                  users[m.userId]!,
            ];

            final horizon = _nightViewBuilder.summarizeHorizon(
              now: now,
              slots: placeSlots,
              shifts: placeShifts,
              users: usersList,
            );

            return PlaceAdminItem(
              p,
              placeSlots.length,
              coordinators,
              guardCount: guardCount,
              uncoveredCount: horizon.uncoveredCount,
              generatedAny: horizon.generatedAny,
              firstGapNight: horizon.firstGapNight,
            );
          }(),
      ];
    },
  );
}
