import '../../../../core/util/combine_latest.dart';
import '../../../members/domain/entities/app_user.dart';
import '../../../members/domain/entities/membership.dart';
import '../../../members/domain/repositories/members_repository.dart';
import '../../../places/domain/entities/place.dart';
import '../../../places/domain/repositories/places_repository.dart';
import '../entities/schedule_data.dart';

/// SHF-8: active guards of this place first, then active guards from other places.
class WatchGuardPicker {
  WatchGuardPicker(this._places, this._members);

  final PlacesRepository _places;
  final MembersRepository _members;

  Stream<GuardPickerData> call(
    String placeId,
  ) => combineLatest<GuardPickerData>(
    [_members.watchUsers(), _members.watchMemberships(), _places.watchPlaces()],
    (v) {
      final users = [
        for (final u in v[0] as List<AppUser>)
          if (u.isActive) u,
      ];
      final ms = v[1] as List<Membership>;
      final names = {for (final p in v[2] as List<Place>) p.id: p.name};
      final here = {
        for (final m in ms)
          if (m.placeId == placeId && m.isGuard) m.userId,
      };
      final members = [
        for (final u in users)
          if (here.contains(u.id)) u,
      ];
      final others = <OtherGuard>[];
      for (final u in users) {
        if (here.contains(u.id)) continue;
        final m = ms.where((x) => x.userId == u.id && x.isGuard).firstOrNull;
        if (m != null) others.add(OtherGuard(u, names[m.placeId] ?? ''));
      }
      return GuardPickerData(members, others);
    },
  );
}
