import '../../../schedule/domain/entities/shift.dart';
import 'planned_alarm.dart';

/// ALM-1, ALM-4. Decides WHAT alarms to schedule from the local snapshot.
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
  }) {
    if (!hasSmartphone) return const [];
    final limit = now.add(horizon);
    final out = <PlannedAlarm>[];
    for (final s in shifts) {
      if (!s.guardIds.contains(userId) || disabledShiftIds.contains(s.id)) {
        continue;
      }
      if (!s.start.isAfter(now) || s.start.isAfter(limit)) {
        continue;
      }
      final at = s.start.subtract(lead);
      if (!at.isAfter(now)) continue;
      out.add(
        PlannedAlarm(
          shiftId: s.id,
          at: at,
          title: 'Shift starts soon',
          body: describe(s),
        ),
      );
    }
    return out..sort((a, b) => a.at.compareTo(b.at));
  }
}
