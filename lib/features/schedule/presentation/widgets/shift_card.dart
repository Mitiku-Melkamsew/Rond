import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../domain/entities/night_view.dart';
import '../../domain/entities/shift.dart';

class ShiftCard extends StatelessWidget {
  const ShiftCard(this.view, this.time, this.onTap, {super.key});

  final ShiftView view;
  final CommunityTime time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                time.range(view.shift.start, view.shift.end),
                style: context.text.titleLarge,
              ),
            ),
            if (view.shift.source == ShiftSource.manual)
              const StatusChip('Edited', tone: Tone.accent),
          ],
        ),
        if (view.shift.source == ShiftSource.manual)
          Text(
            time.dayRange(view.shift.start, view.shift.end),
            style: context.text.bodySmall?.copyWith(
              color: context.colors.muted,
            ),
          ),
        if (view.guards.isEmpty)
          Text(
            'No guard assigned',
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.danger,
            ),
          )
        else
          Text.rich(
            TextSpan(
              children: [
                for (var i = 0; i < view.guards.length; i++) ...[
                  if (i > 0)
                    TextSpan(
                      text: ', ',
                      style: context.text.bodyMedium?.copyWith(
                        color: context.colors.muted,
                      ),
                    ),
                  TextSpan(
                    text: view.guards[i].isActive
                        ? view.guards[i].displayName
                        : '${view.guards[i].displayName} (unavailable)',
                    style: context.text.bodyMedium?.copyWith(
                      color: view.guards[i].isActive
                          ? context.colors.muted
                          : context.colors.muted.withAlpha(160),
                      decoration: view.guards[i].isActive
                          ? null
                          : TextDecoration.lineThrough,
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    ),
  );
}
