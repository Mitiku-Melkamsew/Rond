import 'package:flutter/foundation.dart';

import 'ethiopian_calendar.dart';

/// Central time & date display formatter (NFR-USE-2).
/// Pass values already converted to the community time zone (see CommunityTime.toLocal).
abstract final class TimeFormatter {
  static final ValueNotifier<int> version = ValueNotifier<int>(0);
  static bool useEthiopianClock = false;
  static bool useEthiopianCalendar = false;

  static void configure({
    required bool ethiopianClock,
    required bool ethiopianCalendar,
  }) {
    if (useEthiopianClock == ethiopianClock &&
        useEthiopianCalendar == ethiopianCalendar) {
      return;
    }
    useEthiopianClock = ethiopianClock;
    useEthiopianCalendar = ethiopianCalendar;
    version.value++;
  }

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

  /// Ethiopian clock: the period word (Morning, Evening...) is optional. Pass
  /// showPeriod: false where the context already says night (guard screens).
  /// The standard clock always keeps AM/PM, because bare numbers would be ambiguous.
  static String time(DateTime local, {bool showPeriod = true}) {
    final m = local.minute.toString().padLeft(2, '0');
    if (useEthiopianClock) {
      final eth = EthiopianClock.from24h(local.hour, local.minute);
      return showPeriod ? '${eth.hour}:$m ${eth.label}' : '${eth.hour}:$m';
    }
    return standardTime(local);
  }

  /// 12-hour standard clock, whatever the user's clock setting is.
  static String standardTime(DateTime local) {
    final m = local.minute.toString().padLeft(2, '0');
    final h = local.hour % 12 == 0 ? 12 : local.hour % 12;
    return '$h:$m ${local.hour < 12 ? 'AM' : 'PM'}';
  }

  static ({String hm, String period}) split(DateTime local) {
    final m = local.minute.toString().padLeft(2, '0');
    if (useEthiopianClock) {
      final eth = EthiopianClock.from24h(local.hour, local.minute);
      return (hm: '${eth.hour}:$m', period: eth.label);
    }
    final h = local.hour % 12 == 0 ? 12 : local.hour % 12;
    return (hm: '$h:$m', period: local.hour < 12 ? 'AM' : 'PM');
  }

  static String range(DateTime start, DateTime end, {bool showPeriod = true}) =>
      '${time(start, showPeriod: showPeriod)} – ${time(end, showPeriod: showPeriod)}';

  /// Human duration for shift/slot labels: `45 min`, `1 h`, `1 h 30 min`.
  static String duration(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0) return '$m min';
    return m == 0 ? '$h h' : '$h h $m min';
  }

  static String day(DateTime local) {
    if (useEthiopianCalendar) {
      return EthiopianDate.fromGregorian(local).formatShort(gregorian: local);
    }
    return '${_days[local.weekday - 1]} ${local.day} ${_months[local.month - 1]}';
  }
}
