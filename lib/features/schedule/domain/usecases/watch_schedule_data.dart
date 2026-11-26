import '../../../../core/util/combine_latest.dart';
import '../../../members/domain/entities/app_user.dart';
import '../../../members/domain/repositories/members_repository.dart';
import '../../../places/domain/entities/place.dart';
import '../../../places/domain/entities/slot.dart';
import '../../../places/domain/repositories/places_repository.dart';
import '../entities/schedule_data.dart';
import '../entities/shift.dart';
import '../repositories/schedule_repository.dart';

/// Everything the schedule screen needs for one place (SHF-1).
class WatchScheduleData {
  WatchScheduleData(this._places, this._schedule, this._members);

  final PlacesRepository _places;
  final ScheduleRepository _schedule;
  final MembersRepository _members;

  Stream<ScheduleData?> call(String placeId) => combineLatest<ScheduleData?>(
    [
      _places.watchPlaces(),
      _places.watchSlots(placeId),
      _schedule.watchShifts(),
      _members.watchUsers(),
    ],
    (v) {
      final place = (v[0] as List<Place>)
          .where((p) => p.id == placeId)
          .firstOrNull;
      if (place == null) return null;
      return ScheduleData(
        place,
        v[1] as List<Slot>,
        (v[2] as List<Shift>).where((s) => s.placeId == placeId).toList(),
        v[3] as List<AppUser>,
      );
    },
  );
}
