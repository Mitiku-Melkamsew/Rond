import 'package:equatable/equatable.dart';

import '../../../../core/time/community_time.dart';
import '../../../members/domain/entities/app_user.dart';
import '../../../members/domain/entities/membership.dart';
import '../../../schedule/domain/entities/shift.dart';
import 'duty_resolver.dart';
import 'place.dart';
import 'slot.dart';

class DutyGuard extends Equatable {
  const DutyGuard({required this.user, required this.shift, this.fromPlace});

  final AppUser user;
  final Shift shift;

  /// Name of the guard's home place when they are covering here from another place (SHF-8).
  final String? fromPlace;

  @override
  List<Object?> get props => [user, shift, fromPlace];
}

class PlaceDuty extends Equatable {
  const PlaceDuty({
    required this.place,
    required this.onDuty,
    required this.nextShift,
    required this.nextGuards,
    this.offDuty = false,
    this.coordinator,
  });

  final Place place;
  final List<DutyGuard> onDuty;
  final Shift? nextShift;
  final List<DutyGuard> nextGuards;

  /// True when nobody is on duty because current time is outside configured watch slots (daytime/break).
  final bool offDuty;
  final AppUser? coordinator;

  @override
  List<Object?> get props => [
    place,
    onDuty,
    nextShift,
    nextGuards,
    offDuty,
    coordinator,
  ];
}

class PlaceDutyBuilder {
  const PlaceDutyBuilder(this._resolver, {this.time});

  final DutyResolver _resolver;
  final CommunityTime? time;

  bool _isInConfiguredSlot(List<Slot> placeSlots, DateTime now) {
    final t = time;
    if (t == null || placeSlots.isEmpty) return false;
    final l = t.toLocal(now);
    final cal = DateTime.utc(l.year, l.month, l.day);
    for (final baseNight in [cal.subtract(const Duration(days: 1)), cal]) {
      for (final slot in placeSlots) {
        final sStart = t.instantFor(
          nightDate: baseNight,
          timeOfDay: slot.startTime,
          dayOffset: slot.startDayOffset,
        );
        final sEnd = sStart.add(Duration(minutes: slot.durationMinutes));
        if (!now.isBefore(sStart) && now.isBefore(sEnd)) return true;
      }
    }
    return false;
  }

  List<PlaceDuty> build({
    required List<Place> places,
    List<Slot> slots = const [],
    required List<Shift> shifts,
    required List<AppUser> users,
    required List<Membership> memberships,
    required DateTime now,
  }) {
    final byId = {for (final u in users) u.id: u};
    final placeName = {for (final p in places) p.id: p.name};

    String? home(String userId, String placeId) {
      final mine = memberships.where((m) => m.userId == userId).toList();
      if (mine.isEmpty || mine.any((m) => m.placeId == placeId)) return null;
      final guardHome = mine.where((m) => m.isGuard).firstOrNull ?? mine.first;
      return placeName[guardHome.placeId];
    }

    List<DutyGuard> guardsOf(Iterable<Shift> list, String placeId) {
      final seen = <String>{};
      return [
        for (final s in list)
          for (final id in s.guardIds)
            if (byId[id] != null && seen.add(id))
              DutyGuard(
                user: byId[id]!,
                shift: s,
                fromPlace: home(id, placeId),
              ),
      ];
    }

    return [
      for (final place in places)
        () {
          final placeShifts = shifts
              .where((s) => s.placeId == place.id)
              .toList();
          final placeSlots = slots.where((s) => s.placeId == place.id).toList();
          final activeShifts = _resolver.onDuty(placeShifts, now);
          final onDutyGuards = guardsOf(activeShifts, place.id);
          final next = _resolver.nextShift(placeShifts, now);
          final inWatchWindow =
              activeShifts.isNotEmpty || _isInConfiguredSlot(placeSlots, now);
          final isOffDuty =
              onDutyGuards.isEmpty && placeSlots.isNotEmpty && !inWatchWindow;
          AppUser? coordinator;
          for (final m in memberships) {
            if (m.placeId == place.id && m.isCoordinator) {
              final u = byId[m.userId];
              if (u != null) {
                coordinator = u;
                break;
              }
            }
          }
          return PlaceDuty(
            place: place,
            onDuty: onDutyGuards,
            nextShift: next,
            nextGuards: next == null ? const [] : guardsOf([next], place.id),
            offDuty: isOffDuty,
            coordinator: coordinator,
          );
        }(),
    ];
  }
}
