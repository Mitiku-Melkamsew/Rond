import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

/// Soft white elevated container used throughout Rond (or custom solid color for hero cards).
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.color,
    this.borderRadius = AppRadius.lg,
    this.showBorder = false,
    this.borderColor,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final double borderRadius;
  final bool showBorder;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final bg = color ?? context.colors.surface;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bordered =
        borderColor != null || showBorder || (isDark && color == null);
    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
        border: bordered
            ? Border.all(color: borderColor ?? context.colors.outline)
            : null,
        boxShadow: isDark
            ? null
            : color != null
            ? [
                BoxShadow(
                  color: color!.withAlpha(46),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ]
            : [
                BoxShadow(
                  color: context.colors.shadow,
                  blurRadius: 14,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? Padding(padding: padding, child: child)
            : InkWell(
                borderRadius: radius,
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              ),
      ),
    );
  }
}
