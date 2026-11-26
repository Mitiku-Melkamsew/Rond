import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'app_card.dart';

class MenuRow extends StatelessWidget {
  const MenuRow(
    this.title, {
    super.key,
    this.subtitle,
    this.onTap,
    this.icon = Icons.chevron_right,
  });
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.text.titleMedium),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: context.text.bodyMedium?.copyWith(
                    color: context.colors.muted,
                  ),
                ),
            ],
          ),
        ),
        Icon(icon, color: context.colors.muted),
      ],
    ),
  );
}
