import '../../../../core/util/combine_latest.dart';
import '../entities/app_user.dart';
import '../entities/membership.dart';
import '../repositories/members_repository.dart';

/// Active users who are not yet members of [placeId].
class WatchAddableUsers {
  WatchAddableUsers(this._members);
  final MembersRepository _members;

  Stream<List<AppUser>> call(String placeId) => combineLatest<List<AppUser>>(
    [_members.watchUsers(), _members.watchMemberships()],
    (v) {
      final inPlace = {
        for (final m in v[1] as List<Membership>)
          if (m.placeId == placeId) m.userId,
      };
      return [
        for (final u in v[0] as List<AppUser>)
          if (u.isActive && !inPlace.contains(u.id)) u,
      ];
    },
  );
}
