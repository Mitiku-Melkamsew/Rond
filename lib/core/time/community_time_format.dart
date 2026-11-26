import 'community_time.dart';
import 'time_formatter.dart';

/// Formats UTC instants in the community time zone, 12-hour style (NFR-USE-2).
extension CommunityTimeFormat on CommunityTime {
  String clock(DateTime utc) => TimeFormatter.time(toLocal(utc));
  String day(DateTime utc) => TimeFormatter.day(toLocal(utc));
  String range(DateTime start, DateTime end) =>
      TimeFormatter.range(toLocal(start), toLocal(end));
  String dayRange(DateTime start, DateTime end) =>
      '${day(start)} · ${range(start, end)}';
}
