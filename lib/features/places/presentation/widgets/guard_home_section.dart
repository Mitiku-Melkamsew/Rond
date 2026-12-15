import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/call_button.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/guard_avatar.dart';
import '../../../../core/widgets/guard_tile.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../members/domain/entities/app_user.dart';
import '../../domain/entities/guard_home_data.dart';
import '../../domain/entities/place_duty.dart';
import '../blocs/places_bloc.dart';
import '../blocs/places_event.dart';

class GuardHomeSection extends StatelessWidget {
  const GuardHomeSection(
    this.home, {
    super.key,
    this.duties = const [],
    this.hasNewUpdate = false,
  });

  final GuardHomeData home;
  final List<PlaceDuty> duties;
  final bool hasNewUpdate;

  static String _countdownLabel(DateTime now, DateTime start, DateTime end) {
    if (!start.isAfter(now) && end.isAfter(now)) {
      final rem = end.difference(now).inMinutes;
      if (rem <= 1) return 'Ends in 1 min';
      if (rem < 60) return 'Ends in $rem min';
      final h = rem ~/ 60;
      final m = rem % 60;
      return m == 0 ? 'Ends in $h h' : 'Ends in $h h $m min';
    }
    final diff = start.difference(now);
    final mins = diff.inMinutes;
    if (mins <= 1) return 'Starts in 1 min';
    if (mins < 60) return 'Starts in $mins min';
    final hours = diff.inHours;
    final rem = mins % 60;
    return rem == 0 ? 'Starts in $hours h' : 'Starts in $hours h $rem min';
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
    final now = nowUtc();
    final today = home.todayShift;
    final upcoming = home.upcomingShifts;
    if (today == null && upcoming.isEmpty) return const SizedBox.shrink();

    final c = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // No watch tonight, but has a future watch: show calm "No watch tonight" card.
    if (today != null && !home.hasWatchTonight) {
      final nextDay = time.day(today.shift.start);
      final nextRange = time.range(
        today.shift.start,
        today.shift.end,
        showPeriod: false,
      );
      return AppCard(
        color: c.surface,
        borderRadius: AppRadius.xl,
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('No watch tonight', style: context.text.titleLarge),
            Gap.xs,
            Text(
              'Your next watch is $nextDay, $nextRange.',
              style: context.text.bodyMedium?.copyWith(color: c.muted),
            ),
            Gap.md,
            FilledButton.tonal(
              onPressed: () => context.go('/my-shifts'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, AppSizes.pill),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                backgroundColor: c.surfaceSubtle,
                foregroundColor: context.scheme.onSurface,
              ),
              child: const Text('See my shifts'),
            ),
          ],
        ),
      );
    }

    if (today == null) return const SizedBox.shrink();

    final onDutyNow =
        !today.shift.start.isAfter(now) && today.shift.end.isAfter(now);
    final alarmOff = !home.alarmsEnabled || !today.alarmOn;
    final nextShift = home.nextShift;
    final nextGuards = home.nextGuards;
    final showNextShift = nextShift != null && nextGuards.isNotEmpty;

    final heroColor = isDark ? c.primarySoft : context.scheme.primary;
    final heroFg = isDark ? context.scheme.onSurface : context.scheme.onPrimary;
    final heroMuted = isDark
        ? c.muted
        : context.scheme.onPrimary.withAlpha(220);
    final heroPillBg = isDark
        ? c.primary.withAlpha(36)
        : context.scheme.onPrimary.withAlpha(42);
    final heroSubtleBg = isDark
        ? c.surface
        : context.scheme.onPrimary.withAlpha(32);

    final heroCard = AppCard(
      color: heroColor,
      borderColor: isDark ? c.primaryBorder : null,
      borderRadius: AppRadius.xl,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (onDutyNow) ...[
            Text(
              'On duty now',
              style: context.text.labelMedium?.copyWith(
                color: isDark ? c.success : context.scheme.onPrimary,
              ),
            ),
            Gap.xs,
          ],
          Text(
            time.range(today.shift.start, today.shift.end, showPeriod: false),
            style: context.text.displayLarge?.copyWith(
              color: heroFg,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Gap.sm,
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        today.placeName,
                        style: context.text.titleLarge?.copyWith(color: heroFg),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (hasNewUpdate) ...[
                      Gap.sm,
                      Tooltip(
                        message: 'New place update',
                        child: Container(
                          key: const ValueKey('new-place-update'),
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: c.danger,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: heroPillBg,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  _countdownLabel(now, today.shift.start, today.shift.end),
                  style: context.text.labelSmall?.copyWith(
                    color: heroFg,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          if (alarmOff) ...[
            Gap.md,
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: c.warningSoft,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Alarm is off',
                          style: context.text.labelMedium?.copyWith(
                            color: c.warning,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          'You may miss this shift.',
                          style: context.text.bodySmall?.copyWith(
                            color: c.warning,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Gap.sm,
                  FilledButton(
                    onPressed: () => _turnOnAlarm(context, today.shift.id),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, AppSizes.pill),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                    ),
                    child: const Text('Turn on'),
                  ),
                ],
              ),
            ),
          ],
          Gap.lg,
          if (home.todayCompanions.isNotEmpty) ...[
            Text(
              'With you',
              style: context.text.bodyMedium?.copyWith(color: heroMuted),
            ),
            Gap.xs,
            for (final comp in home.todayCompanions)
              GuardTile(
                name: comp.displayName,
                phone: comp.phone,
                dormant: !comp.isActive,
                inverse: !isDark,
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                trailing: CallButton(
                  name: comp.displayName,
                  phone: comp.phone,
                  inverse: true,
                ),
              ),
          ] else ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: heroSubtleBg,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'You’re on your own tonight',
                    style: context.text.titleMedium?.copyWith(color: heroFg),
                  ),
                  if (home.coordinator != null) ...[
                    Gap.sm,
                    FilledButton.tonalIcon(
                      onPressed: () => launchUrl(
                        Uri(scheme: 'tel', path: home.coordinator!.phone),
                      ),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, AppSizes.pill),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        backgroundColor: isDark
                            ? c.surfaceSubtle
                            : context.scheme.onPrimary.withAlpha(46),
                        foregroundColor: heroFg,
                      ),
                      icon: const Icon(
                        Icons.phone_outlined,
                        size: AppSizes.icon,
                      ),
                      label: const Text('Call coordinator'),
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (showNextShift) ...[
            Gap.md,
            Text(
              'Next to you · ${time.range(nextShift.start, nextShift.end, showPeriod: false)}',
              style: context.text.bodyMedium?.copyWith(color: heroMuted),
            ),
            Gap.sm,
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final g in nextGuards)
                  _CompactCallChip(
                    user: g,
                    surfaceColor: isDark
                        ? c.surface
                        : context.scheme.onPrimary.withAlpha(36),
                    foregroundColor: heroFg,
                    borderColor: isDark
                        ? c.primaryBorder
                        : context.scheme.onPrimary.withAlpha(60),
                  ),
              ],
            ),
          ] else if (home.isLastShiftTonight) ...[
            Gap.md,
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: heroSubtleBg,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.nightlight_outlined,
                    size: AppSizes.icon,
                    color: heroMuted,
                  ),
                  Gap.sm,
                  Expanded(
                    child: Text(
                      'You’re the last shift tonight',
                      style: context.text.titleMedium?.copyWith(
                        color: heroFg,
                        fontSize: AppFont.body,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );

    if (duties.isNotEmpty || home.otherPlacesSameShiftToday.isEmpty) {
      return heroCard;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heroCard,
        Gap.lg,
        const SectionLabel('Other places'),
        Gap.xs,
        for (final other in home.otherPlacesSameShiftToday) ...[
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(other.placeName, style: context.text.titleMedium),
                Gap.xs,
                for (final g in other.guards)
                  GuardTile(
                    name: g.displayName,
                    phone: g.phone,
                    dormant: !g.isActive,
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xs,
                    ),
                    trailing: CallButton(name: g.displayName, phone: g.phone),
                  ),
              ],
            ),
          ),
          Gap.sm,
        ],
      ],
    );
  }
}

class _CompactCallChip extends StatelessWidget {
  const _CompactCallChip({
    required this.user,
    required this.surfaceColor,
    required this.foregroundColor,
    required this.borderColor,
  });

  final AppUser user;
  final Color surfaceColor;
  final Color foregroundColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.md);
    return Material(
      color: surfaceColor,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: () => launchUrl(Uri(scheme: 'tel', path: user.phone)),
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.callChip),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GuardAvatar(name: user.displayName, size: 32),
              Gap.sm,
              Text(
                user.displayName.split(' ').first,
                style: context.text.titleMedium?.copyWith(
                  color: foregroundColor,
                  fontSize: AppFont.body,
                ),
              ),
              Gap.sm,
              Icon(
                Icons.phone_outlined,
                size: AppSizes.icon,
                color: foregroundColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
