import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import 'gap.dart';

/// Shared rounded modal bottom sheet scaffold with top drag handle cleanly matching the UI system.
class AppSheet extends StatelessWidget {
  const AppSheet({
    super.key,
    required this.children,
    this.title,
    this.subtitle,
    this.header,
  });

  final String? title;
  final String? subtitle;
  final Widget? header;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSizes.pagePadding,
          AppSpacing.md,
          AppSizes.pagePadding,
          AppSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: c.outline,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
            Gap.lg,
            ?header,
            if (title != null) ...[
              Text(title!, style: context.text.titleLarge),
              if (subtitle != null) ...[
                Gap.xs,
                Text(
                  subtitle!,
                  style: context.text.bodyMedium?.copyWith(color: c.muted),
                ),
              ],
              Gap.md,
            ],
            ...children,
          ],
        ),
      ),
    );
  }
}
