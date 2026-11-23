/// The ONLY place where times become text (NFR-USE-2). 12-hour format, e.g. 5:00 AM.
/// Pass values already converted to the community time zone (see CommunityTime.toLocal).
abstract final class TimeFormatter {
  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String time(DateTime local) {
    final h = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final m = local.minute.toString().padLeft(2, '0');
    return '$h:$m ${local.hour < 12 ? 'AM' : 'PM'}';
  }

  static String range(DateTime start, DateTime end) =>
      '${time(start)} – ${time(end)}';

  static String day(DateTime local) =>
      '${_days[local.weekday - 1]} ${local.day} ${_months[local.month - 1]}';
}
