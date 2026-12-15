import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/gap.dart';

/// AVL-3: available/unavailable segmented control and return-date option pills.
class AvailabilitySegmented extends StatelessWidget {
  const AvailabilitySegmented({
    super.key,
    required this.unavailableSelected,
    required this.onChanged,
  });

  final bool unavailableSelected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.outline),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentTile(
              label: 'Available',
              icon: Icons.check_rounded,
              selected: !unavailableSelected,
              bg: c.successSoft,
              fg: c.success,
              onTap: () => onChanged(false),
            ),
          ),
          Gap.xs,
          Expanded(
            child: _SegmentTile(
              label: 'Unavailable',
              selected: unavailableSelected,
              bg: c.warningSoft,
              fg: c.warning,
              onTap: () => onChanged(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentTile extends StatelessWidget {
  const _SegmentTile({
    required this.label,
    this.icon,
    required this.selected,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(AppRadius.md);
    return Material(
      color: selected ? bg : Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.minTap),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: AppSizes.icon, color: selected ? fg : c.muted),
                Gap.xs,
              ],
              Text(
                label,
                style: context.text.titleMedium?.copyWith(
                  color: selected ? fg : c.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class OptionPill extends StatelessWidget {
  const OptionPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: selected ? c.primary : c.surface,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.pill),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: selected ? c.primary : c.outline),
          ),
          child: Text(
            label,
            style: context.text.labelLarge?.copyWith(
              fontSize: AppFont.body,
              color: selected ? onColor(c.primary) : context.scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
