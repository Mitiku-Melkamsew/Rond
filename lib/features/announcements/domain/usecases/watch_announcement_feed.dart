import '../../../../core/util/combine_latest.dart';
import '../../../auth/domain/entities/current_user.dart';
import '../../../auth/domain/entities/permissions.dart';
import '../../../auth/domain/repositories/auth_repository.dart';
import '../../../places/domain/entities/place.dart';
import '../../../places/domain/repositories/places_repository.dart';
import '../entities/announcement.dart';
import '../entities/feed_item.dart';
import '../repositories/announcements_repository.dart';

/// ANN-3: all announcements, newest first, with place name and manage rights.
class WatchAnnouncementFeed {
  WatchAnnouncementFeed(
    this._repo,
    this._places,
    this._auth,
    this._permissions,
  );
  final AnnouncementsRepository _repo;
  final PlacesRepository _places;
  final AuthRepository _auth;
  final Permissions _permissions;

  Stream<List<FeedItem>> call() => combineLatest<List<FeedItem>>(
    [
      _repo.watchAnnouncements(),
      _places.watchPlaces(),
      _auth.watchCurrentUser(),
    ],
    (v) {
      final names = {for (final p in v[1] as List<Place>) p.id: p.name};
      final me = v[2] as CurrentUser?;
      return [
        for (final a in v[0] as List<Announcement>)
          FeedItem(
            a,
            a.placeId == null ? null : names[a.placeId],
            me != null && _permissions.canPostAnnouncement(me, a.placeId),
          ),
      ];
    },
  );
}
