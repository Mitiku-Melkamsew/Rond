import '../../../core/clock/clock.dart';
import '../../../core/util/combine_latest.dart';
import '../../announcements/domain/announcement.dart';
import '../../announcements/domain/announcements_repository.dart';
import '../../members/domain/members_repository.dart';
import '../../schedule/domain/schedule_repository.dart';
import 'place_duty.dart';
import 'places_repository.dart';

/// DUT-1: places with who is on duty now. Works offline from the local snapshot and
/// recomputes every 30 seconds so shift boundaries update without user action (DUT-4).
class WatchPlaceDuties {
  WatchPlaceDuties(
    this._places,
    this._schedule,
    this._members,
    this._builder,
    this._clock,
  );
  final PlacesRepository _places;
  final ScheduleRepository _schedule;
  final MembersRepository _members;
  final PlaceDutyBuilder _builder;
  final Clock _clock;

  Stream<List<PlaceDuty>> call() => combineLatest<List<PlaceDuty>>(
    [
      _places.watchPlaces(),
      _schedule.watchShifts(),
      _members.watchUsers(),
      ticks(const Duration(seconds: 30)),
    ],
    (v) => _builder.build(
      places: v[0],
      shifts: v[1],
      users: v[2],
      now: _clock.now(),
    ),
  );
}

class PlaceDetailData {
  const PlaceDetailData({required this.duty, required this.announcements});
  final PlaceDuty? duty;
  final List<Announcement> announcements;
}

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
          final duty = duties.where((d) => d.place.id == placeId).firstOrNull;
          return PlaceDetailData(
            duty: duty,
            announcements: all
                .where((a) => a.placeId == null || a.placeId == placeId)
                .toList(),
          );
        },
      );
}
