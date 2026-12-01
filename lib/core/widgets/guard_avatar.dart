import 'package:flutter/material.dart';

import '../text/name_casing.dart';
import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_tokens.dart';

/// Soft pastel circular avatar showing a guard's initials (e.g. "SW", "DK").
class GuardAvatar extends StatelessWidget {
  const GuardAvatar({
    super.key,
    required this.name,
    this.size = AppSizes.avatar,
    this.inverse = false,
  });

  final String name;
  final double size;
  final bool inverse;

  static String initialsOf(String raw) {
    final clean = NameCasing.titleCase(raw).trim();
    if (clean.isEmpty) return '?';
    final parts = clean.split(RegExp(r'\s+'));
    if (parts.length == 1) {
      final word = parts.first;
      return word.length >= 2
          ? word.substring(0, 2).toUpperCase()
          : word.toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = inverse
        ? (AppPalette.primaryOnDark, Colors.white)
        : context.colors.avatarTone(name);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Text(
        initialsOf(name),
        style: TextStyle(
          color: fg,
          fontSize: size * 0.36,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}
