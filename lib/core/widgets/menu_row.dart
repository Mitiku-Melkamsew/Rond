import 'package:flutter/material.dart';

import 'app_card.dart';
import 'app_tile.dart';

class MenuRow extends StatelessWidget {
  const MenuRow(
    this.title, {
    super.key,
    this.subtitle,
    this.onTap,
    this.icon = Icons.chevron_right,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final IconData icon;
  final Widget? leading;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: EdgeInsets.zero,
    child: AppTile(
      title: title,
      subtitle: subtitle,
      leading: leading,
      onTap: onTap,
      showChevron: icon == Icons.chevron_right,
      trailing: icon == Icons.chevron_right ? null : Icon(icon),
    ),
  );
}
