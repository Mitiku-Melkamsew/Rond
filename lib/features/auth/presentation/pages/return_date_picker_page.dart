import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/clock/clock.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/ethiopian_calendar.dart';
import '../../../../core/time/time_formatter.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../app/injection.dart';

/// Custom return-date picker matching Pick a date.png (supports Ethiopian & Gregorian calendars).
class ReturnDatePickerPage extends StatefulWidget {
  const ReturnDatePickerPage({super.key, this.initialDate});

  final DateTime? initialDate;

  @override
  State<ReturnDatePickerPage> createState() => _ReturnDatePickerPageState();
}

class _ReturnDatePickerPageState extends State<ReturnDatePickerPage> {
  late final DateTime _todayUtc;
  late DateTime _selectedUtc;

  // Ethiopian cursor
  late int _ethYear;
  late int _ethMonth;

  // Gregorian cursor
  late int _gYear;
  late int _gMonth;

  @override
  void initState() {
    super.initState();
    final time = context.read<CommunityTime>();
    final now = sl.isRegistered<Clock>()
        ? sl<Clock>().now()
        : DateTime.now().toUtc();
    final local = time.toLocal(now);
    _todayUtc = DateTime.utc(local.year, local.month, local.day);
    final init = widget.initialDate ?? _todayUtc.add(const Duration(days: 3));
    _selectedUtc = init.isBefore(_todayUtc.add(const Duration(days: 1)))
        ? _todayUtc.add(const Duration(days: 1))
        : DateTime.utc(init.year, init.month, init.day);

    final eth = EthiopianDate.fromGregorian(_selectedUtc);
    _ethYear = eth.year;
    _ethMonth = eth.month;
    _gYear = _selectedUtc.year;
    _gMonth = _selectedUtc.month;
  }

  void _prevMonth() {
    setState(() {
      if (TimeFormatter.useEthiopianCalendar) {
        if (_ethMonth == 1) {
          _ethMonth = 13;
          _ethYear--;
        } else {
          _ethMonth--;
        }
      } else {
        if (_gMonth == 1) {
          _gMonth = 12;
          _gYear--;
        } else {
          _gMonth--;
        }
      }
    });
  }

  void _nextMonth() {
    setState(() {
      if (TimeFormatter.useEthiopianCalendar) {
        if (_ethMonth == 13) {
          _ethMonth = 1;
          _ethYear++;
        } else {
          _ethMonth++;
        }
      } else {
        if (_gMonth == 12) {
          _gMonth = 1;
          _gYear++;
        } else {
          _gMonth++;
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final useEth = TimeFormatter.useEthiopianCalendar;
    const weekdays = ['Se', 'Ma', 'Ro', 'Ha', 'Ar', 'Ki', 'Eh'];
    const gWeekdays = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
    const gMonths = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    final String monthTitle;
    final int firstWeekday; // 1 = Mon .. 7 = Sun
    final int dayCount;
    final List<DateTime> dayDates;

    if (useEth) {
      monthTitle = '${EthiopianDate.monthNames[_ethMonth - 1]} $_ethYear';
      dayCount = EthiopianDate.daysInMonth(_ethYear, _ethMonth);
      dayDates = [
        for (var d = 1; d <= dayCount; d++)
          EthiopianDate(_ethYear, _ethMonth, d).toGregorianUtc(),
      ];
      firstWeekday = dayDates.first.weekday;
    } else {
      monthTitle = '${gMonths[_gMonth - 1]} $_gYear';
      dayCount = DateTime.utc(_gYear, _gMonth + 1, 0).day;
      dayDates = [
        for (var d = 1; d <= dayCount; d++) DateTime.utc(_gYear, _gMonth, d),
      ];
      firstWeekday = dayDates.first.weekday;
    }

    final leadingEmpty = firstWeekday - 1;
    final totalCells = leadingEmpty + dayCount;
    final headers = useEth ? weekdays : gWeekdays;

    return AppPage(
      title: 'Back on',
      bottom: SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: () => context.pop(_selectedUtc),
          child: const Text('Done'),
        ),
      ),
      children: [
        Row(
          children: [
            _NavCircleButton(
              icon: Icons.chevron_left_rounded,
              tooltip: 'Previous month',
              onTap: _prevMonth,
            ),
            Expanded(
              child: Text(
                monthTitle,
                textAlign: TextAlign.center,
                style: context.text.titleMedium,
              ),
            ),
            _NavCircleButton(
              icon: Icons.chevron_right_rounded,
              tooltip: 'Next month',
              onTap: _nextMonth,
            ),
          ],
        ),
        Gap.xs,
        Row(
          children: [
            for (final w in headers)
              Expanded(
                child: Text(
                  w,
                  textAlign: TextAlign.center,
                  style: context.text.bodySmall?.copyWith(color: c.muted),
                ),
              ),
          ],
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: totalCells,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: AppSpacing.xs,
            crossAxisSpacing: AppSpacing.xs,
          ),
          itemBuilder: (context, index) {
            if (index < leadingEmpty) return const SizedBox.shrink();
            final dayNum = index - leadingEmpty + 1;
            final dateUtc = dayDates[dayNum - 1];
            final isPastOrToday = !dateUtc.isAfter(_todayUtc);
            final isSelected =
                dateUtc.year == _selectedUtc.year &&
                dateUtc.month == _selectedUtc.month &&
                dateUtc.day == _selectedUtc.day;
            final bg = isSelected ? c.primary : c.surface;
            final fg = isSelected
                ? onColor(c.primary)
                : (isPastOrToday ? c.faint : context.scheme.onSurface);
            return Material(
              color: bg,
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.md),
                onTap: isPastOrToday
                    ? null
                    : () => setState(() => _selectedUtc = dateUtc),
                child: Center(
                  child: Text(
                    '$dayNum',
                    style: context.text.titleMedium?.copyWith(
                      color: fg,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        Gap.sm,
        Text(
          '${TimeFormatter.day(_selectedUtc)}. You’ll be available again from this day.',
          style: context.text.bodyMedium?.copyWith(color: c.muted),
        ),
      ],
    );
  }
}

class _NavCircleButton extends StatelessWidget {
  const _NavCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: tooltip,
      child: Material(
        color: c.surfaceSubtle,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox.square(
            dimension: AppSizes.pill,
            child: Icon(icon, color: context.scheme.onSurface),
          ),
        ),
      ),
    );
  }
}
