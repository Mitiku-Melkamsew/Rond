import '../../../../core/util/combine_latest.dart';
import '../../../announcements/domain/entities/announcement.dart';
import '../../../announcements/domain/repositories/announcements_repository.dart';
import '../entities/place_detail_data.dart';
import '../entities/place_duty.dart';
import 'watch_place_duties.dart';

/// DUT-2: one place with on-duty guards, the next shift and its announcements.
class WatchPlaceDetail {
  WatchPlaceDetail(this._duties, this._announcements);
  final WatchPlaceDuties _duties;
  final AnnouncementsRepository _announcements;

  Stream<PlaceDetailData> call(String placeId) =>
      combineLatest<PlaceDetailData>(
        [_duties(), _announcements.watchAnnouncements()],
        (v) {
          final duties = v[0] as List<PlaceDuty>;
          final all = v[1] as List<Announcement>;
          return PlaceDetailData(
            duty: duties.where((d) => d.place.id == placeId).firstOrNull,
            announcements: all
                .where((a) => a.placeId == null || a.placeId == placeId)
                .toList(),
          );
        },
      );
}
