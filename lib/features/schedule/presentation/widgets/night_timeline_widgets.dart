import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/time_formatter.dart';
import '../../../../core/widgets/gap.dart';
import '../../domain/entities/night_rotation_planner.dart';

/// Draggable divider between two consecutive shifts on a vertical night timeline.
class NightBoundaryHandle extends StatefulWidget {
  const NightBoundaryHandle({
    super.key,
    required this.tooltip,
    required this.onDrag,
  });

  final String tooltip;
  final ValueChanged<int> onDrag;

  @override
  State<NightBoundaryHandle> createState() => _NightBoundaryHandleState();
}

class _NightBoundaryHandleState extends State<NightBoundaryHandle> {
  double _pixels = 0;

  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.resizeUpDown,
    child: Tooltip(
      message: widget.tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragStart: (_) => _pixels = 0,
        onVerticalDragUpdate: (details) {
          _pixels += details.delta.dy;
          final minutes = (_pixels / 2).truncate();
          if (minutes == 0) return;
          _pixels -= minutes * 2;
          widget.onDrag(minutes);
        },
        child: SizedBox(
          height: 28,
          child: Row(
            children: [
              const SizedBox(width: AppSizes.timelineGutter),
              Expanded(
                child: Row(
                  children: [
                    Container(
                      height: 2,
                      width: 18,
                      color: context.colors.outline,
                    ),
                    Gap.xs,
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: context.scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Icon(
                        Icons.drag_handle,
                        size: 18,
                        color: context.colors.muted,
                      ),
                    ),
                    Gap.xs,
                    Expanded(
                      child: Container(
                        height: 2,
                        color: context.colors.outline,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

int draftStartMinutes(NightShiftDraft d) =>
    d.startDayOffset * 1440 + d.startTime.inMinutes;

int draftsEndMinutes(List<NightShiftDraft> drafts) =>
    draftStartMinutes(drafts.last) + drafts.last.durationMinutes;

String nightMinuteLabel(int minutes) {
  final local = DateTime(2026, 1, 1, (minutes ~/ 60) % 24, minutes % 60);
  return TimeFormatter.time(local, showPeriod: false);
}

String nightDurationLabel(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return '$m min';
  if (m == 0) return '${h}h';
  return '${h}h ${m}m';
}
