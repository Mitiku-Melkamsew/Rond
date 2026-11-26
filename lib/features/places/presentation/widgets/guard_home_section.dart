import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/guard_tile.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../domain/entities/guard_home_data.dart';

class GuardHomeSection extends StatelessWidget {
  const GuardHomeSection(this.home, {super.key});
  final GuardHomeData home;

  @override
  Widget build(BuildContext context) {
    final time = context.read<CommunityTime>();
    final today = home.todayShift;
    final upcoming = home.upcomingShifts;
    if (today == null && upcoming.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (today != null) ...[
          const SectionLabel('My watch today'),
          AppCard(
            onTap: () => context.go('/places/${today.shift.placeId}'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        today.placeName,
                        style: context.text.titleLarge,
                      ),
                    ),
                    StatusChip(
                      today.alarmOn ? 'Alarm on' : 'Alarm off',
                      tone: today.alarmOn ? Tone.accent : Tone.neutral,
                    ),
                  ],
                ),
                Gap.xs,
                Text(
                  time.dayRange(today.shift.start, today.shift.end),
                  style: context.text.bodyMedium?.copyWith(
                    color: context.colors.muted,
                  ),
                ),
                Gap.md,
                Text('With you on this watch', style: context.text.titleMedium),
                if (home.todayCompanions.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Watching solo tonight.',
                      style: context.text.bodyMedium?.copyWith(
                        color: context.colors.muted,
                      ),
                    ),
                  )
                else
                  for (final c in home.todayCompanions)
                    GuardTile(
                      name: c.displayName,
                      phone: c.phone,
                      dormant: !c.isActive,
                    ),
              ],
            ),
          ),
          if (home.otherPlacesSameShiftToday.isNotEmpty) ...[
            Gap.sm,
            const SectionLabel('Other places on this watch today'),
            for (final g in home.otherPlacesSameShiftToday)
              AppCard(
                onTap: () => context.go('/places/${g.placeId}'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            g.placeName,
                            style: context.text.titleMedium,
                          ),
                        ),
                        Text(
                          time.range(g.shift.start, g.shift.end),
                          style: context.text.bodySmall?.copyWith(
                            color: context.colors.muted,
                          ),
                        ),
                      ],
                    ),
                    Gap.xs,
                    for (final u in g.guards)
                      GuardTile(
                        name: u.displayName,
                        phone: u.phone,
                        dormant: !u.isActive,
                      ),
                  ],
                ),
              ),
          ],
        ],
        if (upcoming.isNotEmpty) ...[
          Gap.sm,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SectionLabel('My upcoming shifts'),
              TextButton(
                onPressed: () => context.go('/my-shifts'),
                child: const Text('All shifts'),
              ),
            ],
          ),
          AppCard(
            child: Column(
              children: [
                for (var i = 0; i < upcoming.take(3).length; i++) ...[
                  if (i > 0) const Divider(),
                  () {
                    final s = upcoming[i];
                    final compText = s.companions.isEmpty
                        ? ''
                        : ' · with ${s.companions.map((c) => c.displayName).join(', ')}';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      onTap: () => context.go('/places/${s.shift.placeId}'),
                      title: Text(s.placeName, style: context.text.titleMedium),
                      subtitle: Text(
                        '${time.dayRange(s.shift.start, s.shift.end)}$compText',
                        style: context.text.bodySmall?.copyWith(
                          color: context.colors.muted,
                        ),
                      ),
                      trailing: StatusChip(
                        s.alarmOn ? 'Alarm on' : 'Off',
                        tone: s.alarmOn ? Tone.accent : Tone.neutral,
                      ),
                    );
                  }(),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
