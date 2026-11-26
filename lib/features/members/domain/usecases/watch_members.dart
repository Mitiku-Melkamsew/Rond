import '../../../../core/util/combine_latest.dart';
import '../../../places/domain/entities/slot.dart';
import '../../../places/domain/repositories/places_repository.dart';
import '../entities/app_user.dart';
import '../entities/member_item.dart';
import '../entities/membership.dart';
import '../repositories/members_repository.dart';

/// MEM-1: members of a place. Rotating guards first (by order), fixed guards, then coordinators.
class WatchMembers {
  WatchMembers(this._members, this._places);
  final MembersRepository _members;
  final PlacesRepository _places;

  Stream<MembersData> call(String placeId) => combineLatest<MembersData>(
    [
      _members.watchMemberships(),
      _members.watchUsers(),
      _places.watchSlots(placeId),
    ],
    (v) {
      final users = {for (final u in v[1] as List<AppUser>) u.id: u};
      final slots = v[2] as List<Slot>;
      int rank(Membership m) =>
          !m.isGuard ? 2 : (m.fixedSlotId != null ? 1 : 0);
      final items =
          [
            for (final m in v[0] as List<Membership>)
              if (m.placeId == placeId && users[m.userId] != null)
                MemberItem(
                  m,
                  users[m.userId]!,
                  slots.where((s) => s.id == m.fixedSlotId).firstOrNull,
                ),
          ]..sort((a, b) {
            final r = rank(a.membership).compareTo(rank(b.membership));
            if (r != 0) return r;
            return (a.membership.rotationOrder ?? 1 << 30).compareTo(
              b.membership.rotationOrder ?? 1 << 30,
            );
          });
      return MembersData(items, slots);
    },
  );
}
