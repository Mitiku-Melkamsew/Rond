import '../../../../core/clock/clock.dart';
import '../../../../core/util/combine_latest.dart';
import '../../../places/domain/entities/place.dart';
import '../../../places/domain/repositories/places_repository.dart';
import '../../../schedule/domain/entities/shift.dart';
import '../../../schedule/domain/repositories/schedule_repository.dart';
import '../entities/app_user.dart';
import '../entities/membership.dart';
import '../entities/user_admin_item.dart';
import '../repositories/members_repository.dart';

class WatchUserAdminItems {
  WatchUserAdminItems(this._members, this._schedule, this._clock, this._places);
  final MembersRepository _members;
  final ScheduleRepository _schedule;
  final Clock _clock;
  final PlacesRepository _places;

  Stream<List<UserAdminItem>> call() => combineLatest<List<UserAdminItem>>(
    [
      _members.watchUsers(),
      _schedule.watchShifts(),
      _members.watchMemberships(),
      _places.watchPlaces(),
    ],
    (v) {
      final now = _clock.now();
      final shifts = v[1] as List<Shift>;
      final memberships = v[2] as List<Membership>;
      final placeNames = {
        for (final p in v[3] as List<Place>) p.id: p.displayName,
      };
      return [
        for (final u in v[0] as List<AppUser>)
          UserAdminItem(
            u,
            shifts
                .where((s) => s.end.isAfter(now) && s.guardIds.contains(u.id))
                .length,
            placeNames: [
              for (final m in memberships)
                if (m.userId == u.id && placeNames.containsKey(m.placeId))
                  placeNames[m.placeId]!,
            ]..sort(),
          ),
      ];
    },
  );
}
