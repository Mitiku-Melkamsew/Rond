import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import 'gap.dart';
import 'status_chip.dart';

/// Single reusable list tile used across all Rond screens for uniform typography,
/// spacing, avatars/icons, status chips, and trailing actions.
class AppTile extends StatelessWidget {
  const AppTile({
    super.key,
    required this.title,
    this.subtitle,
    this.subtitleWidget,
    this.subtitleTone,
    this.leading,
    this.badge,
    this.badgeTone = Tone.primary,
    this.dormant = false,
    this.inverse = false,
    this.trailing,
    this.showChevron = false,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.md,
    ),
  });

  final String title;
  final String? subtitle;
  final Widget? subtitleWidget;
  final Tone? subtitleTone;
  final Widget? leading;
  final String? badge;
  final Tone badgeTone;
  final bool dormant;
  final bool inverse;
  final Widget? trailing;
  final bool showChevron;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final titleColor = inverse
        ? context.scheme.onPrimary
        : (dormant ? c.muted : context.scheme.onSurface);
    final subColor = inverse
        ? context.scheme.onPrimary.withAlpha(220)
        : (subtitleTone != null ? c.tone(subtitleTone!) : c.muted);

    final row = Padding(
      padding: padding,
      child: Row(
        children: [
          if (leading != null) ...[leading!, Gap.md],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      title,
                      style: context.text.titleMedium?.copyWith(
                        color: titleColor,
                        decoration: dormant ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    if (dormant)
                      const StatusChip('Unavailable', tone: Tone.neutral),
                    if (badge != null) StatusChip(badge!, tone: badgeTone),
                  ],
                ),
                if (subtitleWidget != null) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  subtitleWidget!,
                ] else if (subtitle != null) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    subtitle!,
                    style: context.text.bodyMedium?.copyWith(color: subColor),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            Gap.sm,
            trailing!,
          ] else if (showChevron) ...[
            Gap.sm,
            Icon(
              Icons.chevron_right,
              color: inverse
                  ? context.scheme.onPrimary.withAlpha(200)
                  : c.muted,
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: row,
    );
  }
}
