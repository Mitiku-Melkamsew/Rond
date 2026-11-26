import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/guard_tile.dart';
import '../../domain/entities/affected_guard.dart';

/// AFF-1, AFF-2: a reminder to call guards whose duty changed (not stored).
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
      Text(
        'The schedule changed. Call these guards to tell them.',
        style: context.text.bodyLarge?.copyWith(color: context.colors.muted),
      ),
      AppCard(
        child: Column(
          children: [
            for (final r in rows)
              GuardTile(name: r.name, phone: r.phone, subtitle: r.description),
          ],
        ),
      ),
      Text(
        'This list is a reminder only and is not saved.',
        style: context.text.bodySmall?.copyWith(color: context.colors.muted),
      ),
    ],
  );
}
