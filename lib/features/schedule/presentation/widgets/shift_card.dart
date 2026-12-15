import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/time/time_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/dashed_card.dart';
import '../../../../core/widgets/guard_avatar.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../members/domain/entities/app_user.dart';
import '../../domain/entities/night_view.dart';
import '../../domain/entities/shift.dart';

/// Left-rail time stamp matching Screenshot 5 ("3:00\nAM", "6:30\nAM").
class TimeRailStamp extends StatelessWidget {
  const TimeRailStamp({super.key, required this.utc, required this.time});
  final DateTime utc;
  final CommunityTime time;

  @override
  Widget build(BuildContext context) {
    final parts = TimeFormatter.split(time.toLocal(utc));
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            parts.hm,
            style: context.text.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              height: 1.1,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            parts.period,
            style: context.text.bodySmall?.copyWith(
              color: context.colors.muted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shift timeline card (grouped white guard rows, or dashed red gap card when nobody is assigned).
class ShiftCard extends StatelessWidget {
  const ShiftCard(
    this.view,
    this.time,
    this.onTap, {
    super.key,
    this.onGuardTap,
    this.onAddGuard,
    this.showAddGuard = true,
  });

  final ShiftView view;
  final CommunityTime time;
  final VoidCallback onTap;
  final ValueChanged<AppUser>? onGuardTap;
  final VoidCallback? onAddGuard;
  final bool showAddGuard;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (view.guards.isEmpty) {
      return DashedCard(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Nobody',
                    style: context.text.titleMedium?.copyWith(color: c.danger),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    time.range(view.shift.start, view.shift.end),
                    style: context.text.bodySmall?.copyWith(color: c.muted),
                  ),
                ],
              ),
            ),
            if (showAddGuard)
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
                onPressed: onAddGuard ?? onTap,
                child: const Text('Add guard'),
              ),
          ],
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      borderRadius: AppRadius.lg,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < view.guards.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            () {
              final g = view.guards[i];
              return InkWell(
                onTap: onGuardTap != null ? () => onGuardTap!(g) : onTap,
                child: Row(
                  children: [
                    GuardAvatar(name: g.displayName, size: 40),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        g.displayName,
                        style: context.text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: g.isActive
                              ? context.scheme.onSurface
                              : c.muted,
                          decoration: g.isActive
                              ? null
                              : TextDecoration.lineThrough,
                        ),
                      ),
                    ),
                    if (!g.isActive)
                      const StatusChip('Unavailable', tone: Tone.neutral),
                    if (!g.isActive &&
                        i == 0 &&
                        view.shift.source == ShiftSource.manual)
                      const SizedBox(width: AppSpacing.xs),
                    if (i == 0 && view.shift.source == ShiftSource.manual)
                      const StatusChip('Edited', tone: Tone.primary),
                  ],
                ),
              );
            }(),
          ],
        ],
      ),
    );
  }
}

/// Dashed red gap card for uncovered windows that have no 0-guard shift object directly matching them.
class GapTimelineCard extends StatelessWidget {
  const GapTimelineCard({
    super.key,
    required this.rangeText,
    required this.onAddGuard,
  });

  final String rangeText;
  final VoidCallback? onAddGuard;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DashedCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nobody',
                  style: context.text.titleMedium?.copyWith(color: c.danger),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  rangeText,
                  style: context.text.bodySmall?.copyWith(color: c.muted),
                ),
              ],
            ),
          ),
          if (onAddGuard != null)
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 38),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
              onPressed: onAddGuard,
              child: const Text('Add guard'),
            ),
        ],
      ),
    );
  }
}
