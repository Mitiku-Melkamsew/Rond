import '../../../../core/clock/clock.dart';
import '../../../../core/util/combine_latest.dart';
import '../../../auth/domain/entities/current_user.dart';
import '../../../auth/domain/repositories/auth_repository.dart';
import '../../../members/domain/entities/app_user.dart';
import '../../../members/domain/repositories/members_repository.dart';
import '../../../places/domain/entities/place.dart';
import '../../../places/domain/repositories/places_repository.dart';
import '../../../schedule/domain/entities/shift.dart';
import '../../../schedule/domain/repositories/schedule_repository.dart';
import '../entities/alarm_settings_data.dart';
import '../entities/my_shift.dart';
import '../repositories/alarm_settings_repository.dart';

/// MYS-1: my upcoming shifts across all places, with alarm toggles and companions.
class WatchMyShifts {
  WatchMyShifts(
    this._auth,
    this._schedule,
    this._places,
    this._settings,
    this._clock, {
    MembersRepository? members,
  }) : _members = members;

  final AuthRepository _auth;
  final ScheduleRepository _schedule;
  final PlacesRepository _places;
  final AlarmSettingsRepository _settings;
  final Clock _clock;
  final MembersRepository? _members;

  Stream<List<MyShift>> call() => combineLatest<List<MyShift>>(
    [
      _auth.watchCurrentUser(),
      _schedule.watchShifts(),
      _places.watchPlaces(),
      _settings.watch(),
      ticks(const Duration(minutes: 1)),
      if (_members != null) _members.watchUsers(),
    ],
    (v) {
      final me = v[0] as CurrentUser?;
      if (me == null) return const [];
      final now = _clock.now();
      final names = {for (final p in v[2] as List<Place>) p.id: p.displayName};
      final settings = v[3] as AlarmSettingsData;
      final users = _members == null
          ? const <String, AppUser>{}
          : {for (final u in v[5] as List<AppUser>) u.id: u};
      return [
        for (final s in v[1] as List<Shift>)
          if (s.guardIds.contains(me.id) && s.end.isAfter(now))
            MyShift(
              s,
              names[s.placeId] ?? '',
              !settings.disabledShiftIds.contains(s.id),
              companions: [
                for (final id in s.guardIds)
                  if (id != me.id && users[id] != null) users[id]!,
              ],
            ),
      ]..sort((a, b) => a.shift.start.compareTo(b.shift.start));
    },
  );
}
