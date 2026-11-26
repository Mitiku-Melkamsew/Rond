import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import 'app_card.dart';
import 'gap.dart';

/// Loading placeholder shaped like a card.
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    final bar = context.colors.outline;
    Widget line(double f) => FractionallySizedBox(
      widthFactor: f,
      child: Container(
        height: AppSpacing.md,
        decoration: BoxDecoration(
          color: bar,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [line(.4), Gap.lg, line(.7), Gap.md, line(.55)],
      ),
    );
  }
}

class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 3});
  final int count;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < count; i++) ...[const SkeletonCard(), Gap.md],
    ],
  );
}
