import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/gap.dart';
import '../../domain/entities/night_rotation_planner.dart';
import 'night_timeline_widgets.dart';

/// Smallest allowed shift. The nudge buttons disable themselves at this limit.
const int kMinShiftMinutes = 30;

/// One tap on a nudge button moves a boundary by this many minutes.
const int kNudgeMinutes = 5;

/// A long press moves it by this many minutes.
const int kLongNudgeMinutes = 30;

/// "12:00 – 2:25 · 2h 25m" for one shift.
String shiftRangeLabel(NightShiftDraft d) {
  final start = draftStartMinutes(d);
  return '${nightMinuteLabel(start)} – '
      '${nightMinuteLabel(start + d.durationMinutes)} · '
      '${nightDurationLabel(d.durationMinutes)}';
}

/// The one shift timeline used by both Edit night and Rotation setup.
///
/// Every card is at least as tall as its share of the night, so shorter and
/// longer shifts look shorter and longer. Boundaries retain drag and exact-time
/// picking, with nudge buttons as an accessible alternative. Nothing here
/// measures intrinsic sizes.
class ShiftTimeline extends StatelessWidget {
  const ShiftTimeline({
    super.key,
    required this.drafts,
    required this.cardBuilder,
    required this.onNudge,
    required this.onPickBoundary,
    this.pixelsPerHour = 64,
    this.minCardHeight = 84,
    this.endLabel = 'Night ends',
  });

  final List<NightShiftDraft> drafts;

  /// Builds the card for shift [index]; give it [minHeight] so it can resize.
  final Widget Function(BuildContext context, int index, double minHeight)
  cardBuilder;

  /// [boundary] is the index of the shift that starts at the moved time, or
  /// `drafts.length` for the end of the night. [deltaMinutes] is negative to
  /// move it earlier.
  final void Function(int boundary, int deltaMinutes) onNudge;
  final ValueChanged<int> onPickBoundary;

  final double pixelsPerHour;
  final double minCardHeight;
  final String endLabel;

  double _heightFor(NightShiftDraft d) {
    final proportional = d.durationMinutes / 60 * pixelsPerHour;
    return proportional < minCardHeight ? minCardHeight : proportional;
  }

  @override
  Widget build(BuildContext context) {
    if (drafts.isEmpty) return const SizedBox.shrink();
    final last = drafts.length - 1;
    return Column(
      children: [
        _BoundaryStrip(
          label: nightMinuteLabel(draftStartMinutes(drafts.first)),
          caption: 'Night starts',
          onPick: () => onPickBoundary(0),
        ),
        for (var i = 0; i < drafts.length; i++) ...[
          cardBuilder(context, i, _heightFor(drafts[i])),
          if (i < last)
            _BoundaryStrip(
              label: nightMinuteLabel(draftStartMinutes(drafts[i + 1])),
              canEarlier:
                  drafts[i].durationMinutes - kNudgeMinutes >= kMinShiftMinutes,
              canLater:
                  drafts[i + 1].durationMinutes - kNudgeMinutes >=
                  kMinShiftMinutes,
              onNudge: (d) => onNudge(i + 1, d),
              onPick: () => onPickBoundary(i + 1),
              onDrag: (d) => onNudge(i + 1, d),
            ),
        ],
        _BoundaryStrip(
          label: nightMinuteLabel(draftsEndMinutes(drafts)),
          caption: endLabel,
          canEarlier:
              drafts[last].durationMinutes - kNudgeMinutes >= kMinShiftMinutes,
          canLater: true,
          onNudge: (d) => onNudge(drafts.length, d),
          onPick: () => onPickBoundary(drafts.length),
        ),
      ],
    );
  }
}

/// A shift card for [ShiftTimeline]: title, time range, optional delete icon and
/// optional content (for example the guards).
class ShiftTimelineCard extends StatelessWidget {
  const ShiftTimelineCard({
    super.key,
    required this.minHeight,
    required this.title,
    required this.subtitle,
    this.onDelete,
    this.child,
  });

  final double minHeight;
  final String title;
  final String subtitle;
  final VoidCallback? onDelete;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final content = child;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: context.text.titleMedium),
                      Text(
                        subtitle,
                        style: context.text.bodySmall?.copyWith(
                          color: context.colors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onDelete != null)
                  IconButton(
                    tooltip: 'Delete shift',
                    icon: Icon(
                      Icons.delete_outline,
                      size: AppSizes.icon,
                      color: context.colors.danger,
                    ),
                    onPressed: onDelete,
                  ),
              ],
            ),
            if (content != null) ...[Gap.xs, content],
          ],
        ),
      ),
    );
  }
}

class _BoundaryStrip extends StatelessWidget {
  const _BoundaryStrip({
    required this.label,
    this.caption,
    this.canEarlier = false,
    this.canLater = false,
    this.onNudge,
    this.onPick,
    this.onDrag,
  });

  final String label;
  final String? caption;
  final bool canEarlier;
  final bool canLater;

  /// Null for a time that cannot be moved (the start of the night).
  final ValueChanged<int>? onNudge;
  final VoidCallback? onPick;
  final ValueChanged<int>? onDrag;

  @override
  Widget build(BuildContext context) {
    final nudge = onNudge;
    final line = Expanded(
      child: Divider(height: 1, color: context.colors.outline),
    );
    return SizedBox(
      height: AppSizes.minTap + AppSpacing.sm,
      child: Row(
        children: [
          line,
          if (nudge != null)
            _NudgeButton(
              icon: Icons.remove,
              tooltip: '$kNudgeMinutes minutes earlier',
              onTap: canEarlier ? () => nudge(-kNudgeMinutes) : null,
              onLongPress: canEarlier ? () => nudge(-kLongNudgeMinutes) : null,
            ),
          _BoundaryLabel(
            label: label,
            caption: caption,
            onPick: onPick,
            onDrag: onDrag,
          ),
          if (nudge != null)
            _NudgeButton(
              icon: Icons.add,
              tooltip: '$kNudgeMinutes minutes later',
              onTap: canLater ? () => nudge(kNudgeMinutes) : null,
              onLongPress: canLater ? () => nudge(kLongNudgeMinutes) : null,
            ),
          line,
        ],
      ),
    );
  }
}

class _BoundaryLabel extends StatefulWidget {
  const _BoundaryLabel({
    required this.label,
    this.caption,
    this.onPick,
    this.onDrag,
  });

  final String label;
  final String? caption;
  final VoidCallback? onPick;
  final ValueChanged<int>? onDrag;

  @override
  State<_BoundaryLabel> createState() => _BoundaryLabelState();
}

class _BoundaryLabelState extends State<_BoundaryLabel> {
  double _pixels = 0;

  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: widget.onDrag == null
        ? SystemMouseCursors.click
        : SystemMouseCursors.resizeUpDown,
    child: Tooltip(
      message: widget.onDrag == null
          ? 'Tap to set time'
          : 'Drag to move this time · tap to set exactly',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onPick,
        onVerticalDragStart: widget.onDrag == null ? null : (_) => _pixels = 0,
        onVerticalDragUpdate: widget.onDrag == null
            ? null
            : (details) {
                _pixels += details.delta.dy;
                final minutes = (_pixels / 4).truncate() * 5;
                if (minutes == 0) return;
                _pixels -= minutes / 5 * 4;
                widget.onDrag!(minutes);
              },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.caption != null)
                Text(
                  widget.caption!,
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.muted,
                  ),
                ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.onDrag != null)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.xs),
                      child: Icon(
                        Icons.drag_handle,
                        size: 18,
                        color: context.colors.muted,
                      ),
                    ),
                  Text(widget.label, style: context.text.titleMedium),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _NudgeButton extends StatelessWidget {
  const _NudgeButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    required this.onLongPress,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: onTap != null,
        label: tooltip,
        excludeSemantics: true,
        child: Material(
          color: c.surfaceSubtle,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            onLongPress: onLongPress,
            child: SizedBox.square(
              dimension: AppSizes.minTap - 2,
              child: Icon(
                icon,
                size: AppSizes.iconMedium,
                color: onTap == null ? c.faint : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
