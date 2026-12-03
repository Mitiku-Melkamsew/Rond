import '../../../../core/util/combine_latest.dart';
import '../../../auth/domain/entities/current_user.dart';
import '../../../auth/domain/entities/permissions.dart';
import '../../../auth/domain/repositories/auth_repository.dart';
import '../../../places/domain/entities/place.dart';
import '../../../places/domain/repositories/places_repository.dart';

/// ANN-1, ANN-2: places the current user may post an announcement to.
class WatchPostablePlaces {
  WatchPostablePlaces(this._places, this._auth, this._permissions);

  final PlacesRepository _places;
  final AuthRepository _auth;
  final Permissions _permissions;

  Stream<List<Place>> call() => combineLatest<List<Place>>(
    [_places.watchPlaces(), _auth.watchCurrentUser()],
    (v) {
      final me = v[1] as CurrentUser?;
      if (me == null) return const [];
      return [
        for (final p in v[0] as List<Place>)
          if (_permissions.canPostAnnouncement(me, p.id)) p,
      ]..sort((a, b) => a.displayName.compareTo(b.displayName));
    },
  );
}
