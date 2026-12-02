import 'package:flutter/material.dart' show TimeOfDay;

/// Ethiopian 13-month calendar date (year, month 1..13, day 1..30).
class EthiopianDate {
  const EthiopianDate(this.year, this.month, this.day);

  final int year;
  final int month; // 1 = Meskerem .. 13 = Pagume
  final int day; // 1..30 (Pagume: 1..5 or 1..6)

  static const int _ethiopianEpochJdn = 1724221; // Meskerem 1, 1 E.C.

  static const List<String> monthNames = [
    'Meskerem',
    'Tikimt',
    'Hidar',
    'Tahsas',
    'Tir',
    'Yekatit',
    'Megabit',
    'Miazia',
    'Ginbot',
    'Sene',
    'Hamle',
    'Nehase',
    'Pagume',
  ];

  static const List<String> weekdayNames = [
    'Segno',
    'Maksegno',
    'Rob',
    'Hamus',
    'Arb',
    'Kidame',
    'Ehud',
  ];

  static bool isLeapYear(int ethYear) => ethYear % 4 == 3;

  static int daysInMonth(int ethYear, int ethMonth) =>
      ethMonth < 13 ? 30 : (isLeapYear(ethYear) ? 6 : 5);

  static int _gregorianToJdn(int year, int month, int day) {
    final a = (14 - month) ~/ 12;
    final y = year + 4800 - a;
    final m = month + 12 * a - 3;
    return day +
        (153 * m + 2) ~/ 5 +
        365 * y +
        y ~/ 4 -
        y ~/ 100 +
        y ~/ 400 -
        32045;
  }

  static DateTime _jdnToGregorian(int jdn) {
    final a = jdn + 32044;
    final b = (4 * a + 3) ~/ 146097;
    final c = a - (146097 * b) ~/ 4;
    final d = (4 * c + 3) ~/ 1461;
    final e = c - (1461 * d) ~/ 4;
    final m = (5 * e + 2) ~/ 153;
    final day = e - (153 * m + 2) ~/ 5 + 1;
    final month = m + 3 - 12 * (m ~/ 10);
    final year = 100 * b + d - 4800 + (m ~/ 10);
    return DateTime.utc(year, month, day);
  }

  factory EthiopianDate.fromGregorian(DateTime date) {
    final jdn = _gregorianToJdn(date.year, date.month, date.day);
    final d = jdn - _ethiopianEpochJdn;
    final cycles = d >= 0 ? d ~/ 1461 : -((-d + 1460) ~/ 1461);
    final r = d - cycles * 1461;
    final int yOff;
    final int doy;
    if (r < 365) {
      yOff = 0;
      doy = r;
    } else if (r < 730) {
      yOff = 1;
      doy = r - 365;
    } else if (r <= 1095) {
      yOff = 2;
      doy = r - 730;
    } else {
      yOff = 3;
      doy = r - 1096;
    }
    return EthiopianDate(cycles * 4 + yOff + 1, doy ~/ 30 + 1, doy % 30 + 1);
  }

  DateTime toGregorianUtc() {
    final jdn =
        _ethiopianEpochJdn +
        365 * (year - 1) +
        (year ~/ 4) +
        30 * (month - 1) +
        (day - 1);
    return _jdnToGregorian(jdn);
  }

  String get monthName => monthNames[month - 1];

  String formatShort({DateTime? gregorian}) {
    final g = gregorian ?? toGregorianUtc();
    final wd = weekdayNames[g.weekday - 1];
    return '$wd, $monthName $day';
  }

  String formatFull() => '$monthName $day, $year E.C.';
}

/// Ethiopian 12-hour day/night period (Day = 6:00 AM–5:59 PM, Night = 6:00 PM–5:59 AM).
enum EthDayPeriod { day, night }

/// Lossless bidirectional conversion between standard 24h wall-clock time (UTC+3 Ethiopia)
/// and Ethiopian local clock hours (1..12).
abstract final class EthiopianClock {
  /// Converts standard [hour24] (0..23) & [minute] to Ethiopian 12-hour clock.
  static ({int hour, int minute, EthDayPeriod period, String label}) from24h(
    int hour24,
    int minute,
  ) {
    final eth = (hour24 + 6) % 12;
    final hour = eth == 0 ? 12 : eth;
    final period = (hour24 >= 6 && hour24 < 18)
        ? EthDayPeriod.day
        : EthDayPeriod.night;
    final label = switch (hour24) {
      >= 6 && < 12 => 'Morning',
      >= 12 && < 18 => 'Afternoon',
      >= 18 && < 24 => 'Evening',
      _ => 'Night',
    };
    return (hour: hour, minute: minute, period: period, label: label);
  }

  /// Converts Ethiopian [ethHour] (1..12) + [period] back to standard 24h [TimeOfDay].
  static TimeOfDay toStandardTimeOfDay(
    int ethHour,
    int minute,
    EthDayPeriod period,
  ) {
    final normalized = ethHour % 12;
    final h24 = period == EthDayPeriod.day
        ? normalized + 6
        : (normalized + 18) % 24;
    return TimeOfDay(hour: h24, minute: minute);
  }
}
