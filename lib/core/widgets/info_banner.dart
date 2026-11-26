import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import 'gap.dart';

class InfoBanner extends StatelessWidget {
  const InfoBanner(
    this.message, {
    super.key,
    this.tone = Tone.warning,
    this.trailing,
    this.icon = Icons.warning_amber_rounded,
  });
  final String message;
  final Tone tone;
  final Widget? trailing;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: c.container(tone),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: c.tone(tone)),
      ),
      child: Row(
        children: [
          Icon(icon, color: c.tone(tone)),
          Gap.md,
          Expanded(
            child: Text(
              message,
              style: context.text.bodyMedium?.copyWith(color: c.tone(tone)),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
