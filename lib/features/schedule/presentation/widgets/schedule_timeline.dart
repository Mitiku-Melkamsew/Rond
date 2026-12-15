import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../members/domain/entities/app_user.dart';
import '../../domain/entities/night_view.dart';
import '../../domain/entities/shift.dart';
import '../../domain/entities/time_range.dart';
import 'shift_card.dart';

class ScheduleTimeline extends StatelessWidget {
  const ScheduleTimeline({
    super.key,
    required this.view,
    required this.time,
    required this.canManage,
    required this.onShiftAction,
    required this.onAddGuardToShift,
    required this.onAddGuardToGap,
  });

  final NightView view;
  final CommunityTime time;
  final bool canManage;
  final void Function(Shift shift, AppUser? guard) onShiftAction;
  final ValueChanged<Shift> onAddGuardToShift;
  final void Function(TimeRange gap, Shift? previousShift) onAddGuardToGap;

  @override
  Widget build(BuildContext context) {
    final entries = <_TimelineEntry>[
      for (final shiftView in view.shifts)
        _TimelineEntry(start: shiftView.shift.start, shiftView: shiftView),
    ];
    for (final gap in view.uncovered) {
      final hasMatchingEmptyShift = view.shifts.any(
        (shiftView) =>
            shiftView.guards.isEmpty &&
            !shiftView.shift.start.isAfter(gap.start) &&
            !shiftView.shift.end.isBefore(gap.end),
      );
      if (!hasMatchingEmptyShift) {
        entries.add(_TimelineEntry(start: gap.start, gap: gap));
      }
    }
    entries.sort((a, b) => a.start.compareTo(b.start));

    return Column(
      children: [
        for (final entry in entries)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: AppSizes.timelineRailWidth,
                child: TimeRailStamp(utc: entry.start, time: time),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: entry.shiftView != null
                    ? ShiftCard(
                        entry.shiftView!,
                        time,
                        () => onShiftAction(entry.shiftView!.shift, null),
                        showAddGuard: canManage,
                        onGuardTap: canManage
                            ? (_) {}
                            : (guard) =>
                                  onShiftAction(entry.shiftView!.shift, guard),
                        onAddGuard: canManage
                            ? () => onAddGuardToShift(entry.shiftView!.shift)
                            : null,
                      )
                    : GapTimelineCard(
                        rangeText: time.range(entry.gap!.start, entry.gap!.end),
                        onAddGuard: !canManage || view.shifts.isEmpty
                            ? null
                            : () {
                                final previous =
                                    view.shifts
                                        .where(
                                          (shiftView) => !shiftView.shift.start
                                              .isAfter(entry.gap!.start),
                                        )
                                        .lastOrNull ??
                                    view.shifts.firstOrNull;
                                onAddGuardToGap(entry.gap!, previous?.shift);
                              },
                      ),
              ),
            ],
          ),
      ],
    );
  }
}

class _TimelineEntry {
  const _TimelineEntry({required this.start, this.shiftView, this.gap});

  final DateTime start;
  final ShiftView? shiftView;
  final TimeRange? gap;
}
