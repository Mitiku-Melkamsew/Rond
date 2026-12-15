import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';

/// ROT-1: filter pills for the assign-guard sheet.
enum AssignFilter { unassigned, otherShifts, unavailable }

class FilterPill extends StatelessWidget {
  const FilterPill({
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: selected ? context.scheme.primary : c.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: selected ? context.scheme.primary : c.outline,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: context.text.bodySmall?.copyWith(
            color: selected ? context.scheme.onPrimary : null,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
