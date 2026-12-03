import '../../../../core/util/combine_latest.dart';
import '../../../announcements/domain/entities/announcement.dart';
import '../../../announcements/domain/repositories/announcements_repository.dart';
import '../entities/manage_place_summary.dart';
import '../entities/place_detail_data.dart';
import '../entities/place_duty.dart';
import 'watch_manage_place_summary.dart';
import 'watch_place_duties.dart';

/// DUT-2: one place with on-duty guards, the next shift, announcements, and
/// manager gap health when available.
class WatchPlaceDetail {
  WatchPlaceDetail(
    this._duties,
    this._announcements, {
    WatchManagePlaceSummary? watchSummary,
  }) : _watchSummary = watchSummary;

  final WatchPlaceDuties _duties;
  final AnnouncementsRepository _announcements;
  final WatchManagePlaceSummary? _watchSummary;

  Stream<PlaceDetailData> call(String placeId) =>
      combineLatest<PlaceDetailData>(
        [
          _duties(),
          _announcements.watchAnnouncements(),
          if (_watchSummary != null) _watchSummary(placeId),
        ],
        (v) {
          final duties = v[0] as List<PlaceDuty>;
          final all = v[1] as List<Announcement>;
          final summary = _watchSummary != null
              ? v[2] as ManagePlaceSummary?
              : null;
          return PlaceDetailData(
            duty: duties.where((d) => d.place.id == placeId).firstOrNull,
            announcements: all
                .where((a) => a.placeId == null || a.placeId == placeId)
                .toList(),
            hasGeneratedSchedule: summary?.generatedAny ?? false,
            uncoveredCount: summary?.uncoveredCount ?? 0,
            firstGapNight: summary?.firstGapNight,
            firstGapRange: summary?.firstGapRange,
          );
        },
      );
}
