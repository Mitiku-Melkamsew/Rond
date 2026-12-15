import '../../../../core/time/time_formatter.dart';
import '../../domain/entities/slot.dart';

/// Slot start and end time as wall-clock range, e.g. "6:00 PM – 9:00 PM".
String slotLabel(Slot s) {
  final start = DateTime(
    2000,
    1,
    1,
    s.startTime.inHours,
    s.startTime.inMinutes % 60,
  );
  final end = start.add(Duration(minutes: s.durationMinutes));
  return '${TimeFormatter.time(start)} – ${TimeFormatter.time(end)}';
}
