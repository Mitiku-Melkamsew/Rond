import 'package:timezone/timezone.dart' as tz;

/// Converts between the community's wall-clock time and UTC instants (assumption A-1).
/// Call `tzdata.initializeTimeZones()` once at startup (see main.dart).
abstract interface class CommunityTime {
  /// UTC instant for a wall-clock [timeOfDay] on [nightDate], plus [dayOffset] days.
  DateTime instantFor({
    required DateTime nightDate,
    required Duration timeOfDay,
    required int dayOffset,
  });

  /// Converts a UTC instant to community wall-clock time (for display).
  DateTime toLocal(DateTime utc);
}

class TimezoneCommunityTime implements CommunityTime {
  TimezoneCommunityTime(this.zoneName);

  /// Kept in sync with app_settings.time_zone after each snapshot sync.
  String zoneName;

  tz.Location get _loc {
    try {
      return tz.getLocation(zoneName);
    } on tz.LocationNotFoundException {
      if (zoneName == 'Africa/Addis_Ababa') {
        return tz.getLocation('Africa/Nairobi');
      }
      rethrow;
    }
  }

  @override
  DateTime instantFor({
    required DateTime nightDate,
    required Duration timeOfDay,
    required int dayOffset,
  }) => tz.TZDateTime(
    _loc,
    nightDate.year,
    nightDate.month,
    nightDate.day + dayOffset,
    timeOfDay.inHours,
    timeOfDay.inMinutes % 60,
  ).toUtc();

  @override
  DateTime toLocal(DateTime utc) => tz.TZDateTime.from(utc, _loc);
}
