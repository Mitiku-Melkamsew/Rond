import 'package:equatable/equatable.dart';

import '../../members/domain/member.dart';
import '../../schedule/domain/shift.dart';
import 'duty_resolver.dart';
import 'place.dart';

class DutyGuard extends Equatable {
  const DutyGuard({required this.user, required this.shift});
  final AppUser user;
  final Shift shift;

  @override
  List<Object?> get props => [user, shift];
}

class PlaceDuty extends Equatable {
  const PlaceDuty({
    required this.place,
    required this.onDuty,
    required this.nextShift,
    required this.nextGuards,
  });
  final Place place;
  final List<DutyGuard> onDuty;
  final Shift? nextShift;
  final List<AppUser> nextGuards;

  @override
  List<Object?> get props => [place, onDuty, nextShift, nextGuards];
}

class PlaceDutyBuilder {
  const PlaceDutyBuilder(this._resolver);
  final DutyResolver _resolver;

  List<PlaceDuty> build({
    required List<Place> places,
    required List<Shift> shifts,
    required List<AppUser> users,
    required DateTime now,
  }) {
    final byId = {for (final u in users) u.id: u};
    return [
      for (final place in places)
        () {
          final placeShifts = shifts
              .where((s) => s.placeId == place.id)
              .toList();
          final onDutyShifts = _resolver.onDuty(placeShifts, now);
          final seen = <String>{};
          final onDuty = <DutyGuard>[
            for (final s in onDutyShifts)
              for (final id in s.guardIds)
                if (byId[id] != null && seen.add(id))
                  DutyGuard(user: byId[id]!, shift: s),
          ];
          final next = _resolver.nextShift(placeShifts, now);
          final nextGuards = [
            if (next != null)
              for (final id in next.guardIds)
                if (byId[id] != null) byId[id]!,
          ];
          return PlaceDuty(
            place: place,
            onDuty: onDuty,
            nextShift: next,
            nextGuards: nextGuards,
          );
        }(),
    ];
  }
}
