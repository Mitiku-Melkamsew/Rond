import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/grouped_card.dart';
import '../../../../core/widgets/guard_tile.dart';
import '../../../../core/widgets/status_icon_circle.dart';
import '../../domain/entities/affected_guard.dart';

/// AFF-1, AFF-2: reminder to call guards whose duty changed (not stored).
class AffectedGuardsPage extends StatelessWidget {
  const AffectedGuardsPage({super.key, required this.rows});
  final List<AffectedRow> rows;

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Tell these guards',
    bottom: FilledButton(
      onPressed: () => context.pop(),
      child: const Text('Done'),
    ),
    children: [
      const Center(
        child: StatusIconCircle(
          icon: Icons.check,
          tone: Tone.success,
          size: 52,
        ),
      ),
      Text(
        'Call them now so they know.',
        textAlign: TextAlign.center,
        style: context.text.bodyLarge?.copyWith(color: context.colors.muted),
      ),
      Gap.xs,
      GroupedCard(
        children: [
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xs,
              ),
              child: GuardTile(
                name: r.name,
                phone: r.phone,
                subtitle: r.description,
              ),
            ),
        ],
      ),
      Text(
        'This list is a reminder only and is not saved.',
        textAlign: TextAlign.center,
        style: context.text.bodySmall?.copyWith(color: context.colors.muted),
      ),
    ],
  );
}
