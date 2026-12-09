import 'package:flutter/material.dart';
import 'package:rond/core/theme/app_tokens.dart';

import '../text/name_casing.dart';
import '../theme/app_colors.dart';
import 'app_tile.dart';
import 'call_button.dart';
import 'guard_avatar.dart';

/// A person row built on [AppTile]: pastel avatar, formatted name, phone/subtitle, and [CallButton].
class GuardTile extends StatelessWidget {
  const GuardTile({
    super.key,
    required this.name,
    required this.phone,
    this.subtitle,
    this.badge,
    this.dormant = false,
    this.inverse = false,
    this.trailing,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.md,
    ),
  });

  final String name;
  final String phone;
  final String? subtitle;
  final String? badge;
  final bool dormant;
  final bool inverse;
  final Widget? trailing;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final formattedName = NameCasing.titleCase(name);
    final subText = subtitle == null ? phone : '$phone · $subtitle';
    return AppTile(
      padding: padding,
      onTap: onTap,
      leading: GuardAvatar(name: formattedName, inverse: inverse),
      title: formattedName,
      subtitle: subText,
      badge: badge,
      badgeTone: Tone.primary,
      dormant: dormant,
      inverse: inverse,
      trailing:
          trailing ??
          CallButton(name: formattedName, phone: phone, inverse: inverse),
    );
  }
}
