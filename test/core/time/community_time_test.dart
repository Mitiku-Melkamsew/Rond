import 'package:flutter_test/flutter_test.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/core/time/community_time_format.dart';
import 'package:rond/core/time/time_formatter.dart';
import 'package:timezone/data/latest.dart' as tzdata;

void main() {
  setUpAll(tzdata.initializeTimeZones);

  group('TimezoneCommunityTime', () {
    test(
      'NFR-USE-2 A-1 converts wall-clock slot times in Africa/Nairobi (UTC+3) to UTC and back',
      () {
        final time = TimezoneCommunityTime('Africa/Nairobi');
        final night = DateTime.utc(2026, 11, 25);

        final evening = time.instantFor(
          nightDate: night,
          timeOfDay: const Duration(hours: 23, minutes: 30),
          dayOffset: 0,
        );
        final morning = time.instantFor(
          nightDate: night,
          timeOfDay: const Duration(hours: 5, minutes: 0),
          dayOffset: 1,
        );

        expect(evening, DateTime.utc(2026, 11, 25, 20, 30));
        expect(morning, DateTime.utc(2026, 11, 26, 2, 0));
        expect(time.toLocal(morning).hour, 5);
        expect(time.toLocal(morning).day, 26);
      },
    );

    test(
      'NFR-USE-2 CommunityTimeFormat formats UTC instants in community local time',
      () {
        final time = TimezoneCommunityTime('Africa/Nairobi');
        final start = DateTime.utc(2026, 11, 26, 2, 0); // 5:00 AM EAT
        final end = DateTime.utc(2026, 11, 26, 4, 0); // 7:00 AM EAT

        expect(time.clock(start), '5:00 AM');
        expect(time.range(start, end), '5:00 AM – 7:00 AM');
        expect(time.day(start), 'Thu 26 Nov');
        expect(time.dayRange(start, end), 'Thu 26 Nov · 5:00 AM – 7:00 AM');
        expect(TimeFormatter.day(DateTime(2026, 11, 23)), 'Mon 23 Nov');
      },
    );
  });
}
