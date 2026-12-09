import 'community_time.dart';
import 'time_formatter.dart';

/// Formats UTC instants in the community time zone, 12-hour style (NFR-USE-2).
extension CommunityTimeFormat on CommunityTime {
  String clock(DateTime utc, {bool showPeriod = true}) =>
      TimeFormatter.time(toLocal(utc), showPeriod: showPeriod);
  String standardClock(DateTime utc) =>
      TimeFormatter.standardTime(toLocal(utc));
  String day(DateTime utc) => TimeFormatter.day(toLocal(utc));
  String range(DateTime start, DateTime end, {bool showPeriod = true}) =>
      TimeFormatter.range(
        toLocal(start),
        toLocal(end),
        showPeriod: showPeriod,
      );
  String dayRange(DateTime start, DateTime end) =>
      '${day(start)} · ${range(start, end)}';

  /// Short relative label for guard shift cards (`On duty now`, `Tonight`, `Tomorrow`, `In N days`).
  String? relativeShiftLabel(DateTime now, DateTime start, DateTime end) {
    if (!end.isAfter(now)) return 'Ended';
    if (!start.isAfter(now)) return 'On duty now';
    final nowLocal = toLocal(now);
    final startLocal = toLocal(start);
    final nowDay = DateTime.utc(nowLocal.year, nowLocal.month, nowLocal.day);
    final startDay = DateTime.utc(
      startLocal.year,
      startLocal.month,
      startLocal.day,
    );
    final diffDays = startDay.difference(nowDay).inDays;
    if (diffDays <= 0) return startLocal.hour >= 17 || startLocal.hour < 6 ? 'Tonight' : 'Today';
    if (diffDays == 1) return 'Tomorrow';
    if (diffDays <= 6) return 'In $diffDays days';
    return null;
  }
}
