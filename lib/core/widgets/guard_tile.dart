import 'package:flutter/material.dart';

import '../text/name_casing.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import 'call_button.dart';
import 'gap.dart';
import 'status_chip.dart';

/// A person with a phone number and a Call button. [badge] marks e.g. "from Market" (SHF-8).
class GuardTile extends StatelessWidget {
  const GuardTile({
    super.key,
    required this.name,
    required this.phone,
    this.subtitle,
    this.badge,
    this.dormant = false,
    this.trailing,
  });
  final String name;
  final String phone;
  final String? subtitle;
  final String? badge;
  final bool dormant;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final formattedName = NameCasing.titleCase(name);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      formattedName,
                      style: context.text.titleMedium?.copyWith(
                        color: dormant ? context.colors.muted : null,
                        decoration: dormant ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    if (dormant)
                      const StatusChip('Unavailable', tone: Tone.neutral),
                    if (badge != null) StatusChip(badge!, tone: Tone.accent),
                  ],
                ),
                Text(
                  subtitle == null ? phone : '$phone · $subtitle',
                  style: context.text.bodyMedium?.copyWith(
                    color: context.colors.muted,
                  ),
                ),
              ],
            ),
          ),
          Gap.sm,
          trailing ?? CallButton(name: formattedName, phone: phone),
        ],
      ),
    );
  }
}
