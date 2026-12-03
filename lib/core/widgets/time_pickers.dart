import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../time/ethiopian_calendar.dart';
import '../time/time_formatter.dart';
import 'app_sheet.dart';
import 'gap.dart';

/// Shows an Ethiopian 12-hour (Day/Night) time picker when Ethiopian clock is active,
/// or delegates cleanly to Material's [showTimePicker] in standard mode.
Future<TimeOfDay?> showAppTimePicker(
  BuildContext context, {
  required TimeOfDay initialTime,
}) {
  if (!TimeFormatter.useEthiopianClock) {
    return showTimePicker(
      context: context,
      initialTime: initialTime,
      initialEntryMode: TimePickerEntryMode.input,
    );
  }
  return showModalBottomSheet<TimeOfDay>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _EthiopianTimePickerSheet(initial: initialTime),
  );
}

/// Shows an Ethiopian 13-month date picker when Ethiopian calendar is active,
/// or delegates cleanly to Material's [showDatePicker] in standard mode.
Future<DateTime?> showAppDatePicker(
  BuildContext context, {
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  if (!TimeFormatter.useEthiopianCalendar) {
    return showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
  }
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _EthiopianDatePickerSheet(
      initial: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    ),
  );
}

class _EthiopianTimePickerSheet extends StatefulWidget {
  const _EthiopianTimePickerSheet({required this.initial});
  final TimeOfDay initial;

  @override
  State<_EthiopianTimePickerSheet> createState() =>
      _EthiopianTimePickerSheetState();
}

class _EthiopianTimePickerSheetState extends State<_EthiopianTimePickerSheet> {
  late int _hour;
  late int _minute;
  late EthDayPeriod _period;

  @override
  void initState() {
    super.initState();
    final eth = EthiopianClock.from24h(
      widget.initial.hour,
      widget.initial.minute,
    );
    _hour = eth.hour;
    _minute = eth.minute;
    _period = eth.period;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final previewStd = EthiopianClock.toStandardTimeOfDay(
      _hour,
      _minute,
      _period,
    );
    final previewEth = EthiopianClock.from24h(
      previewStd.hour,
      previewStd.minute,
    );
    final stdLabel =
        '${previewStd.hourOfPeriod == 0 ? 12 : previewStd.hourOfPeriod}:${_minute.toString().padLeft(2, '0')} ${previewStd.period == DayPeriod.am ? 'AM' : 'PM'}';

    return AppSheet(
      title: 'Pick time (Ethiopian)',
      subtitle:
          '${previewEth.hour}:${_minute.toString().padLeft(2, '0')} ${previewEth.label} ($stdLabel standard)',
      children: [
        SegmentedButton<EthDayPeriod>(
          segments: const [
            ButtonSegment(
              value: EthDayPeriod.day,
              label: Text('Day (6 AM–6 PM)'),
            ),
            ButtonSegment(
              value: EthDayPeriod.night,
              label: Text('Night (6 PM–6 AM)'),
            ),
          ],
          selected: {_period},
          onSelectionChanged: (s) => setState(() => _period = s.first),
        ),
        Gap.md,
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: _hour,
                decoration: const InputDecoration(labelText: 'Hour (ET)'),
                items: [
                  for (final h in const [12, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11])
                    DropdownMenuItem(value: h, child: Text('$h')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _hour = v);
                },
              ),
            ),
            Gap.md,
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: (_minute ~/ 5) * 5,
                decoration: const InputDecoration(labelText: 'Minute'),
                items: [
                  for (var m = 0; m < 60; m += 5)
                    DropdownMenuItem(
                      value: m,
                      child: Text(m.toString().padLeft(2, '0')),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _minute = v);
                },
              ),
            ),
          ],
        ),
        Gap.sm,
        Text(
          'Alarms still ring at the exact matching local time in Ethiopia.',
          style: context.text.bodySmall?.copyWith(color: c.muted),
        ),
        Gap.lg,
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            EthiopianClock.toStandardTimeOfDay(_hour, _minute, _period),
          ),
          child: const Text('Use this time'),
        ),
      ],
    );
  }
}

class _EthiopianDatePickerSheet extends StatefulWidget {
  const _EthiopianDatePickerSheet({
    required this.initial,
    required this.firstDate,
    required this.lastDate,
  });

  final DateTime initial;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  State<_EthiopianDatePickerSheet> createState() =>
      _EthiopianDatePickerSheetState();
}

class _EthiopianDatePickerSheetState extends State<_EthiopianDatePickerSheet> {
  late int _year;
  late int _month;
  late int _day;

  @override
  void initState() {
    super.initState();
    final e = EthiopianDate.fromGregorian(widget.initial);
    _year = e.year;
    _month = e.month;
    _day = e.day;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final firstEth = EthiopianDate.fromGregorian(widget.firstDate).year;
    final lastEth = EthiopianDate.fromGregorian(widget.lastDate).year;
    final maxDays = EthiopianDate.daysInMonth(_year, _month);
    final safeDay = _day > maxDays ? maxDays : _day;
    final eth = EthiopianDate(_year, _month, safeDay);
    final greg = eth.toGregorianUtc();
    final outOfRange =
        greg.isBefore(
          DateTime.utc(
            widget.firstDate.year,
            widget.firstDate.month,
            widget.firstDate.day,
          ),
        ) ||
        greg.isAfter(
          DateTime.utc(
            widget.lastDate.year,
            widget.lastDate.month,
            widget.lastDate.day,
          ),
        );

    return AppSheet(
      title: 'Pick date (Ethiopian)',
      subtitle:
          '${eth.formatFull()} · ${greg.year}-${greg.month.toString().padLeft(2, '0')}-${greg.day.toString().padLeft(2, '0')}',
      children: [
        Row(
          children: [
            Expanded(
              flex: 2,
              child: DropdownButtonFormField<int>(
                initialValue: _month,
                decoration: const InputDecoration(labelText: 'Month'),
                items: [
                  for (var m = 1; m <= 13; m++)
                    DropdownMenuItem(
                      value: m,
                      child: Text(EthiopianDate.monthNames[m - 1]),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _month = v);
                },
              ),
            ),
            Gap.sm,
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: safeDay,
                decoration: const InputDecoration(labelText: 'Day'),
                items: [
                  for (var d = 1; d <= maxDays; d++)
                    DropdownMenuItem(value: d, child: Text('$d')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _day = v);
                },
              ),
            ),
            Gap.sm,
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: _year.clamp(firstEth, lastEth),
                decoration: const InputDecoration(labelText: 'Year'),
                items: [
                  for (var y = firstEth; y <= lastEth; y++)
                    DropdownMenuItem(value: y, child: Text('$y')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _year = v);
                },
              ),
            ),
          ],
        ),
        if (outOfRange) ...[
          Gap.sm,
          Text(
            'Date outside allowed range.',
            style: context.text.bodySmall?.copyWith(color: c.danger),
          ),
        ],
        Gap.lg,
        FilledButton(
          onPressed: outOfRange ? null : () => Navigator.pop(context, greg),
          child: const Text('Select date'),
        ),
      ],
    );
  }
}
