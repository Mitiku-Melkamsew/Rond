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
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/grouped_card.dart';
import '../../../../core/widgets/guard_avatar.dart';
import '../../../../core/widgets/guard_tile.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../domain/entities/guard_home_data.dart';
import '../../domain/entities/place_duty.dart';
import '../blocs/places_bloc.dart';
import '../blocs/places_event.dart';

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

  static String _watchLabel(
    CommunityTime time,
    DateTime now,
    DateTime start,
    DateTime end,
  ) {
    if (!start.isAfter(now) && end.isAfter(now)) return 'On duty now';
    if (start.difference(now).inHours < 18) {
      return _countdownLabel(now, start, end);
    }
    return 'Next watch · ${time.day(start)}';
  }

  Future<void> _turnOnAlarm(BuildContext context, String shiftId) async {
    final ok = await confirmDialog(
      context,
      title: 'Turn on this alarm?',
      message: 'Rond will ring before this watch starts.',
      confirmLabel: 'Turn on',
    );
    if (ok && context.mounted) {
      context.read<PlacesBloc>().add(PlacesAlarmTurnedOn(shiftId: shiftId));
    }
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
    final showNextShift =
        nextShift != null &&
        nextGuards.isNotEmpty &&
        (today == null || nextShift.id != today.shift.id);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final heroColor = isDark
        ? AppPalette.darkPrimarySoft
        : context.scheme.primary;
    final heroPillColor = isDark
        ? context.colors.accent.withAlpha(56)
        : AppPalette.primaryOnDark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (today != null) ...[
          AppCard(
            color: heroColor,
            borderColor: isDark ? context.colors.accent.withAlpha(140) : null,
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
                    _AlarmChip(
                      on: home.alarmsEnabled && today.alarmOn,
                      globalOff: !home.alarmsEnabled,
                      onTap: () => _turnOnAlarm(context, today.shift.id),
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
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Gap.sm,
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: heroPillColor,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    _watchLabel(time, now, today.shift.start, today.shift.end),
                    style: context.text.bodySmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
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
          if (showNextShift) ...[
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
          if (home.otherPlacesSameShiftToday.isNotEmpty) ...[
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

class _AlarmChip extends StatelessWidget {
  const _AlarmChip({
    required this.on,
    required this.globalOff,
    required this.onTap,
  });

  final bool on;
  final bool globalOff;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = on
        ? 'Alarm on'
        : globalOff
        ? 'Alarms off · Turn on'
        : 'Alarm off · Turn on';
    return Semantics(
      button: !on,
      label: label,
      child: InkWell(
        onTap: on ? null : onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(36),
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                on ? Icons.alarm_on_outlined : Icons.alarm_add_outlined,
                size: 15,
                color: Colors.white,
              ),
              Gap.xs,
              Text(
                label,
                style: context.text.bodySmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
