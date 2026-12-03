import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/clock/clock.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_tile.dart';
import '../../../../core/widgets/call_button.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/grouped_card.dart';
import '../../../../core/widgets/guard_avatar.dart';
import '../../../../core/widgets/guard_tile.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../domain/entities/guard_home_data.dart';
import '../../domain/entities/place_duty.dart';

class GuardHomeSection extends StatelessWidget {
  const GuardHomeSection(this.home, {super.key, this.duties = const []});

  final GuardHomeData home;
  final List<PlaceDuty> duties;

  static String _countdownLabel(DateTime now, DateTime start, DateTime end) {
    if (!start.isAfter(now) && end.isAfter(now)) return 'On duty now';
    final diff = start.difference(now);
    final mins = diff.inMinutes;
    if (mins <= 1) return 'Starts in 1 min';
    if (mins < 60) return 'Starts in $mins min';
    final hours = diff.inHours;
    final rem = mins % 60;
    return rem == 0 ? 'Starts in $hours h' : 'Starts in $hours h $rem min';
  }

  @override
  Widget build(BuildContext context) {
    final time = context.read<CommunityTime>();
    final now = sl.isRegistered<Clock>()
        ? sl<Clock>().now()
        : DateTime.now().toUtc();
    final today = home.todayShift;
    final upcoming = home.upcomingShifts;
    if (today == null && upcoming.isEmpty) return const SizedBox.shrink();

    final todayDuty = today == null
        ? null
        : duties.where((d) => d.place.id == today.shift.placeId).firstOrNull;
    final nextShift = todayDuty?.nextShift;
    final nextGuards = todayDuty?.nextGuards ?? const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (today != null) ...[
          AppCard(
            color: context.scheme.primary,
            borderRadius: AppRadius.xl,
            padding: const EdgeInsets.all(AppSpacing.xl),
            onTap: () => context.push('/places/${today.shift.placeId}'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        today.placeName,
                        style: context.text.titleMedium?.copyWith(
                          color: Colors.white.withAlpha(230),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (!today.alarmOn)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(36),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          'Alarm off',
                          style: context.text.bodySmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
                Gap.xs,
                Text(
                  time.range(today.shift.start, today.shift.end),
                  style: context.text.headlineMedium?.copyWith(
                    fontSize: AppFont.display,
                    color: Colors.white,
                    height: 1.15,
                  ),
                ),
                Gap.sm,
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppPalette.primaryOnDark,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    _countdownLabel(now, today.shift.start, today.shift.end),
                    style: context.text.bodySmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Gap.lg,
                Text(
                  'With you',
                  style: context.text.bodyMedium?.copyWith(
                    color: Colors.white.withAlpha(220),
                  ),
                ),
                Gap.xs,
                if (home.todayCompanions.isEmpty)
                  Text(
                    'Watching solo tonight.',
                    style: context.text.bodyLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  )
                else
                  for (final c in home.todayCompanions)
                    GuardTile(
                      name: c.displayName,
                      phone: c.phone,
                      dormant: !c.isActive,
                      inverse: true,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                    ),
              ],
            ),
          ),
          if (nextShift != null && nextGuards.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            SectionLabel('Next shift · ${time.clock(nextShift.start)}'),
            GroupedCard(
              children: [
                for (final g in nextGuards)
                  GuardTile(
                    name: g.user.displayName,
                    phone: g.user.phone,
                    dormant: !g.user.isActive,
                  ),
              ],
            ),
          ],
          if (home.otherPlacesSameShiftToday.isNotEmpty && duties.isEmpty) ...[
            Gap.sm,
            const SectionLabel('Other places'),
            GroupedCard(
              children: [
                for (final g in home.otherPlacesSameShiftToday)
                  for (final u in g.guards)
                    AppTile(
                      onTap: () => context.push('/places/${g.placeId}'),
                      leading: GuardAvatar(name: u.displayName),
                      title: u.displayName,
                      subtitle:
                          '${g.placeName} · ${time.range(g.shift.start, g.shift.end)}',
                      dormant: !u.isActive,
                      trailing: CallButton(name: u.displayName, phone: u.phone),
                    ),
              ],
            ),
          ],
        ],
        if (today == null && upcoming.isNotEmpty) ...[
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
          GroupedCard(
            children: [
              for (final s in upcoming.take(3))
                AppTile(
                  onTap: () => context.push('/places/${s.shift.placeId}'),
                  title: s.placeName,
                  subtitle: s.companions.isEmpty
                      ? time.dayRange(s.shift.start, s.shift.end)
                      : '${time.dayRange(s.shift.start, s.shift.end)} · with ${s.companions.map((c) => c.displayName).join(', ')}',
                  trailing: StatusChip(
                    s.alarmOn ? 'Alarm on' : 'Alarm off',
                    tone: s.alarmOn ? Tone.accent : Tone.neutral,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
