import '../../schedule/domain/shift.dart';
import 'alarm_scheduler.dart';

/// ALM-1, ALM-4, ALM-6. Decides WHAT alarms to set; AlarmScheduler does it.
/// Only for the signed-in smartphone guard's own upcoming shifts within [horizon].
class AlarmPlanner {
  const AlarmPlanner();

  List<PlannedAlarm> plan({
    required String userId,
    required List<Shift> shifts,
    required DateTime now,
    required Duration lead,
    required Duration horizon,
    required Set<String> disabledShiftIds,
    required String Function(String placeId) placeName,
  }) => throw UnimplementedError('AlarmPlanner.plan: see SRS ALM-1, ALM-4');
}
