import '../../../../core/util/combine_latest.dart';
import '../../../members/domain/entities/app_user.dart';
import '../../../members/domain/entities/membership.dart';
import '../../../members/domain/repositories/members_repository.dart';
import '../entities/place.dart';
import '../entities/place_admin_item.dart';
import '../entities/slot.dart';
import '../repositories/places_repository.dart';

/// PLC-1, PLC-3: every place with its slot count and coordinators.
class WatchPlaceAdminItems {
  WatchPlaceAdminItems(this._places, this._members);
  final PlacesRepository _places;
  final MembersRepository _members;

  Stream<List<PlaceAdminItem>> call() => combineLatest<List<PlaceAdminItem>>(
    [
      _places.watchPlaces(),
      _places.watchAllSlots(),
      _members.watchUsers(),
      _members.watchMemberships(),
    ],
    (v) {
      final slots = v[1] as List<Slot>;
      final users = {for (final u in v[2] as List<AppUser>) u.id: u};
      final ms = v[3] as List<Membership>;
      return [
        for (final p in v[0] as List<Place>)
          PlaceAdminItem(p, slots.where((s) => s.placeId == p.id).length, [
            for (final m in ms)
              if (m.placeId == p.id &&
                  m.isCoordinator &&
                  users[m.userId] != null)
                users[m.userId]!,
          ]),
      ];
    },
  );
}
