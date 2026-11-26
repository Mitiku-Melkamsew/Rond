import 'dart:async';

import '../../../../core/clock/clock.dart';
import '../../../../core/util/combine_latest.dart';
import '../../../members/domain/entities/app_user.dart';
import '../../../members/domain/entities/membership.dart';
import '../../../members/domain/repositories/members_repository.dart';
import '../../../schedule/domain/entities/shift.dart';
import '../../../schedule/domain/repositories/schedule_repository.dart';
import '../entities/place.dart';
import '../entities/place_duty.dart';
import '../entities/slot.dart';
import '../repositories/places_repository.dart';

/// DUT-1: places with who is on duty now. Recomputes at upcoming boundaries without user action (DUT-4).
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

  Stream<List<PlaceDuty>> call() {
    late StreamController<List<PlaceDuty>> controller;
    StreamSubscription<List<dynamic>>? sub;
    Timer? timer;
    List<dynamic>? latest;
    late void Function() emitNow;

    void scheduleNext(List<Shift> shifts, List<Slot> slots, DateTime now) {
      timer?.cancel();
      DateTime? nextBoundary;
      void consider(DateTime candidate) {
        if (candidate.isAfter(now) &&
            (nextBoundary == null || candidate.isBefore(nextBoundary!))) {
          nextBoundary = candidate;
        }
      }

      for (final s in shifts) {
        consider(s.start);
        consider(s.end);
      }
      final t = _builder.time;
      if (t != null && slots.isNotEmpty) {
        final l = t.toLocal(now);
        final cal = DateTime.utc(l.year, l.month, l.day);
        for (final base in [
          cal.subtract(const Duration(days: 1)),
          cal,
          cal.add(const Duration(days: 1)),
        ]) {
          for (final slot in slots) {
            final start = t.instantFor(
              nightDate: base,
              timeOfDay: slot.startTime,
              dayOffset: slot.startDayOffset,
            );
            consider(start);
            consider(start.add(Duration(minutes: slot.durationMinutes)));
          }
        }
      }
      if (nextBoundary == null) return;
      var wait = nextBoundary!.difference(now);
      const maxWait = Duration(minutes: 15);
      if (wait > maxWait) wait = maxWait;
      if (wait < const Duration(milliseconds: 5)) {
        wait = const Duration(milliseconds: 5);
      }
      timer = Timer(wait, () {
        if (controller.isClosed || latest == null) return;
        emitNow();
      });
    }

    emitNow = () {
      final v = latest!;
      final now = _clock.now();
      final places = v[0] as List<Place>;
      final slots = v[1] as List<Slot>;
      final shifts = v[2] as List<Shift>;
      final users = v[3] as List<AppUser>;
      final memberships = v[4] as List<Membership>;
      controller.add(
        _builder.build(
          places: places,
          slots: slots,
          shifts: shifts,
          users: users,
          memberships: memberships,
          now: now,
        ),
      );
      scheduleNext(shifts, slots, now);
    };

    controller = StreamController<List<PlaceDuty>>(
      onListen: () {
        sub =
            combineLatest<List<dynamic>>([
              _places.watchPlaces(),
              _places.watchAllSlots(),
              _schedule.watchShifts(),
              _members.watchUsers(),
              _members.watchMemberships(),
            ], (v) => v).listen((v) {
              latest = v;
              emitNow();
            }, onError: controller.addError);
      },
      onCancel: () async {
        timer?.cancel();
        await sub?.cancel();
      },
    );
    return controller.stream;
  }
}
