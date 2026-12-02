import '../../../schedule/domain/entities/shift.dart';
import 'offline_alarm_override.dart';
import 'planned_alarm.dart';

/// ALM-1, ALM-4, ALM-6. Decides WHAT alarms to schedule from local snapshot + offline overrides.
class AlarmPlanner {
  const AlarmPlanner();

  List<PlannedAlarm> plan({
    required String userId,
    required List<Shift> shifts,
    required DateTime now,
    required Duration lead,
    required Duration horizon,
    required Set<String> disabledShiftIds,
    required String Function(Shift shift) describe,
    bool hasSmartphone = true,
    List<OfflineAlarmOverride> overrides = const [],
    String Function(OfflineAlarmOverride o)? describeOverride,
  }) {
    if (!hasSmartphone) return const [];
    final limit = now.add(horizon);
    final byShiftOverride = {
      for (final o in overrides)
        if (o.shiftId != null) o.shiftId!: o,
    };
    final out = <PlannedAlarm>[];
    for (final s in shifts) {
      if (!s.guardIds.contains(userId) || disabledShiftIds.contains(s.id)) {
        continue;
      }
      final ov = byShiftOverride[s.id];
      final effectiveStart = ov?.start ?? s.start;
      if (!effectiveStart.isAfter(now) || effectiveStart.isAfter(limit)) {
        continue;
      }
      final at = effectiveStart.subtract(lead);
      if (!at.isAfter(now)) continue;
      out.add(
        PlannedAlarm(
          shiftId: s.id,
          at: at,
          title: 'Shift starts soon',
          body: ov != null && describeOverride != null
              ? describeOverride(ov)
              : describe(s),
        ),
      );
    }
    for (final o in overrides) {
      if (o.shiftId != null || disabledShiftIds.contains(o.id)) continue;
      if (!o.start.isAfter(now) || o.start.isAfter(limit)) continue;
      final at = o.start.subtract(lead);
      if (!at.isAfter(now)) continue;
      out.add(
        PlannedAlarm(
          shiftId: o.id,
          at: at,
          title: 'Offline shift alarm',
          body: describeOverride != null ? describeOverride(o) : o.placeName,
        ),
      );
    }
    return out..sort((a, b) => a.at.compareTo(b.at));
  }
}
