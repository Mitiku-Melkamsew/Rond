import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rond/core/theme/app_theme.dart';
import 'package:rond/core/time/ethiopian_calendar.dart';
import 'package:rond/core/time/time_formatter.dart';
import 'package:rond/core/widgets/time_pickers.dart';

void main() {
  tearDown(() {
    TimeFormatter.configure(ethiopianClock: false, ethiopianCalendar: false);
  });

  group('EthiopianDate', () {
    test(
      'NFR-USE-2 converts key Gregorian dates including leap Pagume 6 cleanly',
      () {
        final newYear2019 = EthiopianDate.fromGregorian(
          DateTime.utc(2026, 9, 11),
        );
        expect(newYear2019.year, 2019);
        expect(newYear2019.month, 1);
        expect(newYear2019.day, 1);
        expect(newYear2019.formatFull(), 'Meskerem 1, 2019 E.C.');
        expect(newYear2019.toGregorianUtc(), DateTime.utc(2026, 9, 11));

        expect(EthiopianDate.isLeapYear(2019), isTrue);
        expect(EthiopianDate.daysInMonth(2019, 13), 6);
        expect(EthiopianDate.daysInMonth(2018, 13), 5);

        final leapPagume6 = EthiopianDate.fromGregorian(
          DateTime.utc(2027, 9, 11),
        );
        expect(leapPagume6.year, 2019);
        expect(leapPagume6.month, 13);
        expect(leapPagume6.day, 6);
        expect(leapPagume6.toGregorianUtc(), DateTime.utc(2027, 9, 11));

        final sample = DateTime.utc(2026, 11, 25);
        final eth = EthiopianDate.fromGregorian(sample);
        expect(eth.toGregorianUtc(), sample);
        expect(eth.formatShort(gregorian: sample), contains(eth.monthName));
      },
    );
  });

  group('EthiopianClock', () {
    test('NFR-USE-2 round-trips every 24h hour and minute cleanly', () {
      final sunrise = EthiopianClock.from24h(6, 0);
      expect(sunrise.hour, 12);
      expect(sunrise.period, EthDayPeriod.day);
      expect(sunrise.label, 'Morning');

      final earlyNight = EthiopianClock.from24h(3, 0);
      expect(earlyNight.hour, 9);
      expect(earlyNight.period, EthDayPeriod.night);
      expect(earlyNight.label, 'Night');

      final evening = EthiopianClock.from24h(21, 15);
      expect(evening.hour, 3);
      expect(evening.period, EthDayPeriod.night);
      expect(evening.label, 'Evening');

      final noon = EthiopianClock.from24h(12, 30);
      expect(noon.hour, 6);
      expect(noon.period, EthDayPeriod.day);
      expect(noon.label, 'Afternoon');

      for (var h = 0; h < 24; h++) {
        for (final m in const [0, 15, 45]) {
          final eth = EthiopianClock.from24h(h, m);
          final back = EthiopianClock.toStandardTimeOfDay(
            eth.hour,
            eth.minute,
            eth.period,
          );
          expect(back, TimeOfDay(hour: h, minute: m));
        }
      }
    });
  });

  group('TimeFormatter', () {
    test(
      'NFR-USE-2 configure updates flags, increments version, and formats Ethiopian UI',
      () {
        final initialVersion = TimeFormatter.version.value;
        TimeFormatter.configure(ethiopianClock: true, ethiopianCalendar: true);
        expect(TimeFormatter.version.value, initialVersion + 1);
        // Same values are a no-op.
        TimeFormatter.configure(ethiopianClock: true, ethiopianCalendar: true);
        expect(TimeFormatter.version.value, initialVersion + 1);

        final local = DateTime(2026, 11, 25, 3, 5);
        expect(TimeFormatter.time(local), '9:05 Night');
        expect(TimeFormatter.split(local), (hm: '9:05', period: 'Night'));
        expect(
          TimeFormatter.range(local, DateTime(2026, 11, 25, 6, 0)),
          '9:05 Night – 12:00 Morning',
        );
        expect(TimeFormatter.day(local), contains('Hidar'));
      },
    );
  });

  group('showAppTimePicker & showAppDatePicker', () {
    testWidgets(
      'NFR-USE-2 Ethiopian pickers select time & date and return Gregorian/24h values',
      (tester) async {
        TimeFormatter.configure(ethiopianClock: true, ethiopianCalendar: true);
        TimeOfDay? pickedTime;
        DateTime? pickedDate;

        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(),
            home: Scaffold(
              body: Builder(
                builder: (context) => Column(
                  children: [
                    TextButton(
                      onPressed: () async {
                        pickedTime = await showAppTimePicker(
                          context,
                          initialTime: const TimeOfDay(hour: 3, minute: 0),
                        );
                      },
                      child: const Text('OpenTime'),
                    ),
                    TextButton(
                      onPressed: () async {
                        pickedDate = await showAppDatePicker(
                          context,
                          initialDate: DateTime(2026, 11, 25),
                          firstDate: DateTime(2025, 1, 1),
                          lastDate: DateTime(2028, 12, 31),
                        );
                      },
                      child: const Text('OpenDate'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('OpenTime'));
        await tester.pumpAndSettle();
        expect(find.text('Pick time (Ethiopian)'), findsOneWidget);
        await tester.tap(find.text('Day (6 AM–6 PM)'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Use this time'));
        await tester.pumpAndSettle();
        expect(pickedTime, const TimeOfDay(hour: 15, minute: 0));

        await tester.tap(find.text('OpenDate'));
        await tester.pumpAndSettle();
        expect(find.text('Pick date (Ethiopian)'), findsOneWidget);
        await tester.tap(find.text('Select date'));
        await tester.pumpAndSettle();
        expect(pickedDate, DateTime.utc(2026, 11, 25));
      },
    );
  });
}
