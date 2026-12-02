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

  static String time(DateTime local) {
    final m = local.minute.toString().padLeft(2, '0');
    if (useEthiopianClock) {
      final eth = EthiopianClock.from24h(local.hour, local.minute);
      return '${eth.hour}:$m ${eth.label}';
    }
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

  static String range(DateTime start, DateTime end) =>
      '${time(start)} – ${time(end)}';

  static String day(DateTime local) {
    if (useEthiopianCalendar) {
      return EthiopianDate.fromGregorian(local).formatShort(gregorian: local);
    }
    return '${_days[local.weekday - 1]} ${local.day} ${_months[local.month - 1]}';
  }
}
