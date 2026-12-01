import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

/// Soft pastel circular icon badge (e.g. green check on Alarms/Done sheets, amber warning on Battery/Autostart).
class StatusIconCircle extends StatelessWidget {
  const StatusIconCircle({
    super.key,
    required this.icon,
    required this.tone,
    this.size = AppSizes.avatar,
  });

  final IconData icon;
  final Tone tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.container(tone),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: size * 0.5, color: c.tone(tone)),
    );
  }
}
