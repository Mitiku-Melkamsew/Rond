import '../../../../core/clock/clock.dart';
import '../../../../core/result/failure.dart';
import '../../../../core/result/result.dart';
import '../../../members/domain/repositories/members_repository.dart';
import '../../../places/domain/repositories/places_repository.dart';
import '../entities/night_view.dart';
import '../entities/rotation_generator.dart';
import '../entities/rotation_guard.dart';
import '../entities/rotation_preview.dart';
import '../entities/shift.dart';
import '../entities/time_range.dart';
import '../repositories/schedule_repository.dart';

/// ROT-1, BR-1b: previews the next 30 nights WITHOUT saving anything.
class PreviewRotation {
  PreviewRotation(
    this._places,
    this._members,
    this._schedule,
    this._generator,
    this._nights,
    this._clock,
  );

  final PlacesRepository _places;
  final MembersRepository _members;
  final ScheduleRepository _schedule;
  final RotationGenerator _generator;
  final NightViewBuilder _nights;
  final Clock _clock;

  Future<Result<RotationPreview>> call(
    String placeId, {
    int nights = 30,
    Map<String, int> initialSlotIndexByGuard = const {},
    DateTime? fromNightOverride,
    bool ignoreExistingManual = false,
  }) async {
    final now = _clock.now();
    final place = (await _places.watchPlaces().first)
        .where((p) => p.id == placeId)
        .firstOrNull;
    if (place == null) {
      return const Err<RotationPreview>(ValidationFailure('Place not found'));
    }
    final slots = [...await _places.watchSlots(placeId).first]
      ..sort((a, b) => a.position.compareTo(b.position));
    if (slots.isEmpty) {
      return const Err<RotationPreview>(
        ValidationFailure('Add at least one slot first'),
      );
    }
    final users = {for (final u in await _members.watchUsers().first) u.id: u};
    final guards = (await _members.watchMemberships().first)
        .where(
          (m) =>
              m.placeId == placeId &&
              m.isGuard &&
              (users[m.userId]?.isActive ?? false),
        )
        .toList();
    final shifts = (await _schedule.watchShifts().first)
        .where((s) => s.placeId == placeId)
        .toList();

    final k = slots.length;
    final slotIndex = {for (var i = 0; i < k; i++) slots[i].id: i};
    final rotatingIds = {
      for (final m in guards)
        if (m.fixedSlotId == null) m.userId,
    };
    final fromNight =
        fromNightOverride ?? _nights.activeOrUpcomingNight(now, slots);

    final effectiveInitial = <String, int>{...initialSlotIndexByGuard};
    if (effectiveInitial.isEmpty && !ignoreExistingManual) {
      for (final s in shifts) {
        if (_nights.nightOf(s.start) != fromNight || s.slotId == null) continue;
        final idx = slotIndex[s.slotId];
        if (idx == null) continue;
        for (final id in s.guardIds) {
          if (rotatingIds.contains(id)) {
            effectiveInitial.putIfAbsent(id, () => idx);
          }
        }
      }
    }

    DateTime? latest;
    if (effectiveInitial.isEmpty) {
      for (final s in shifts) {
        final n = _nights.nightOf(s.start);
        if (!n.isBefore(fromNight)) continue;
        if (s.guardIds.any(rotatingIds.contains) &&
            (latest == null || n.isAfter(latest))) {
          latest = n;
        }
      }
    }
    final fixedSlotIndices = <int>{
      for (final m in guards)
        if (m.fixedSlotId != null && slotIndex[m.fixedSlotId] != null)
          slotIndex[m.fixedSlotId]!,
    };
    final rotatable = [
      for (var j = 0; j < k; j++)
        if (!fixedSlotIndices.contains(j)) j,
    ];
    final cycle = rotatable.isNotEmpty
        ? rotatable
        : [for (var j = 0; j < k; j++) j];

    final last = <String, int>{};
    if (latest != null) {
      final gap = fromNight
          .subtract(const Duration(days: 1))
          .difference(latest)
          .inDays;
      for (final s in shifts) {
        if (_nights.nightOf(s.start) != latest || s.slotId == null) continue;
        final idx = slotIndex[s.slotId];
        if (idx == null) continue;
        for (final id in s.guardIds) {
          if (rotatingIds.contains(id)) {
            if (gap == 0) {
              last.putIfAbsent(id, () => idx);
            } else {
              final pos = cycle.indexOf(idx);
              if (pos >= 0) {
                last.putIfAbsent(id, () => cycle[(pos + gap) % cycle.length]);
              } else {
                var nextPos = cycle.indexWhere((j) => j > idx);
                if (nextPos < 0) nextPos = 0;
                last.putIfAbsent(
                  id,
                  () => cycle[(nextPos + gap - 1) % cycle.length],
                );
              }
            }
          }
        }
      }
    }

    final existing = ignoreExistingManual
        ? const <SlotNight>{}
        : {
            for (final s in shifts)
              if (s.source == ShiftSource.manual && s.slotId != null)
                SlotNight(s.slotId!, _nights.nightOf(s.start)),
          };

    final generated = _generator
        .generate(
          place: place,
          slots: slots,
          guards: [
            for (final m in guards)
              RotationGuard(
                userId: m.userId,
                rotationOrder: m.rotationOrder,
                fixedSlotId: m.fixedSlotId,
              ),
          ],
          fromNight: fromNight,
          nights: nights,
          existing: existing,
          lastSlotIndexByGuard: last,
          initialSlotIndexByGuard: effectiveInitial,
        )
        .where((g) => !g.start.isBefore(now))
        .toList();

    final lastNight = DateTime.utc(
      fromNight.year,
      fromNight.month,
      fromNight.day + nights - 1,
    );
    var to = DateTime.utc(
      fromNight.year,
      fromNight.month,
      fromNight.day + nights,
    );
    for (final s in slots) {
      final slotStart = DateTime.utc(
        lastNight.year,
        lastNight.month,
        lastNight.day + s.startDayOffset,
        s.startTime.inHours,
        s.startTime.inMinutes % 60,
      );
      if (slotStart.isAfter(to)) to = slotStart;
    }
    for (final g in generated) {
      if (!g.start.isBefore(to)) to = g.start;
    }
    to = to.add(const Duration(seconds: 1));

    final current = {
      for (final s in shifts)
        if (s.source == ShiftSource.generated && s.slotId != null)
          '${s.slotId}|${_nights.nightOf(s.start).toIso8601String()}': s
              .guardIds
              .toSet(),
    };
    final byNight = <DateTime, List<RotationPreviewLine>>{};
    var changed = 0;
    for (final g in generated) {
      final gNight = _nights.nightOf(g.start);
      final before = current['${g.slotId}|${gNight.toIso8601String()}'];
      final isChanged =
          before == null ||
          before.length != g.guardIds.length ||
          !before.containsAll(g.guardIds);
      if (isChanged) changed++;
      byNight
          .putIfAbsent(gNight, () => [])
          .add(
            RotationPreviewLine(
              start: g.start,
              end: g.end,
              guardNames: [
                for (final id in g.guardIds) users[id]?.displayName ?? '?',
              ],
              changed: isChanged,
            ),
          );
    }

    final simulated = <Shift>[
      for (final s in shifts)
        if (s.source == ShiftSource.manual ||
            s.start.isBefore(now) ||
            !s.start.isBefore(to))
          s,
      for (final g in generated)
        Shift(
          id: 'sim:${g.slotId}:${_nights.nightOf(g.start).toIso8601String()}',
          placeId: placeId,
          slotId: g.slotId,
          start: g.start,
          end: g.end,
          source: ShiftSource.generated,
          guardIds: g.guardIds,
        ),
    ];
    final uncoveredByNight = <DateTime, List<TimeRange>>{};
    var uncovered = 0;
    for (var i = 0; i < nights; i++) {
      final night = DateTime.utc(
        fromNight.year,
        fromNight.month,
        fromNight.day + i,
      );
      final nv = _nights.build(
        night: night,
        slots: slots,
        shifts: simulated,
        users: users.values.toList(),
      );
      final activeGaps = [
        for (final r in nv.uncovered)
          if (r.end.isAfter(now)) r,
      ];
      if (activeGaps.isNotEmpty) {
        uncoveredByNight[night] = activeGaps;
        uncovered += activeGaps.length;
      }
      if (byNight.containsKey(night) || activeGaps.isNotEmpty) {
        byNight.putIfAbsent(
          night,
          () => [
            for (final sv in nv.shifts)
              if (!sv.shift.start.isBefore(now))
                RotationPreviewLine(
                  start: sv.shift.start,
                  end: sv.shift.end,
                  guardNames: [for (final u in sv.guards) u.displayName],
                  changed: false,
                ),
          ],
        );
      }
    }

    return Ok(
      RotationPreview(
        placeName: place.displayName,
        nights: [
          for (final e in byNight.entries)
            RotationPreviewNight(
              e.key,
              e.value..sort((a, b) => a.start.compareTo(b.start)),
              uncovered: uncoveredByNight[e.key] ?? const [],
            ),
        ]..sort((a, b) => a.date.compareTo(b.date)),
        shifts: generated,
        beforeShifts: shifts,
        usersById: users,
        from: now,
        to: to,
        changedCount: changed,
        uncoveredCount: uncovered,
      ),
    );
  }
}
