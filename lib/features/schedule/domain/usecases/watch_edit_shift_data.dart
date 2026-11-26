import '../../../../core/util/combine_latest.dart';
import '../../../members/domain/entities/app_user.dart';
import '../../../members/domain/entities/membership.dart';
import '../../../members/domain/repositories/members_repository.dart';
import '../../../places/domain/entities/place.dart';
import '../../../places/domain/repositories/places_repository.dart';
import '../entities/schedule_data.dart';
import '../entities/shift.dart';
import '../repositories/schedule_repository.dart';

class WatchEditShiftData {
  WatchEditShiftData(this._places, this._schedule, this._members);

  final PlacesRepository _places;
  final ScheduleRepository _schedule;
  final MembersRepository _members;

  Stream<EditShiftData> call(String shiftId) => combineLatest<EditShiftData>(
    [
      _schedule.watchShifts(),
      _members.watchUsers(),
      _places.watchPlaces(),
      _members.watchMemberships(),
    ],
    (v) {
      final shifts = v[0] as List<Shift>;
      return EditShiftData(
        shifts.where((s) => s.id == shiftId).firstOrNull,
        shifts,
        v[1] as List<AppUser>,
        {for (final p in v[2] as List<Place>) p.id: p.name},
        v[3] as List<Membership>,
      );
    },
  );
}
