import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/guard_tile.dart';
import '../../domain/entities/affected_guard.dart';

/// AFF-1, AFF-2: reminder to call guards whose duty changed (not stored).
class AffectedGuardsPage extends StatelessWidget {
  const AffectedGuardsPage({super.key, required this.rows});
  final List<AffectedRow> rows;

  @override
  Widget build(BuildContext context) {
    final count = rows.length;
    return AppPage(
      title: 'Call these guards',
      headingSubtitle:
          'Schedule changed · $count ${count == 1 ? 'guard' : 'guards'}',
      bottom: FilledButton(
        onPressed: () => context.pop(),
        child: const Text('Back to schedule'),
      ),
      children: [
        for (final r in rows)
          AppCard(
            child: GuardTile(
              name: r.name,
              phone: r.phone,
              subtitle: r.description,
            ),
          ),
        Text(
          'The list stays until you leave this page.',
          style: context.text.bodySmall?.copyWith(color: context.colors.muted),
        ),
      ],
    );
  }
}
