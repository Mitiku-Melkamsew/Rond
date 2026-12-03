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
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_tile.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/grouped_card.dart';
import '../../../../core/widgets/guard_tile.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../../core/widgets/status_icon_circle.dart';
import '../../../schedule/domain/entities/shift.dart';
import '../../../sync/presentation/widgets/sync_chip.dart';
import '../blocs/my_shifts_bloc.dart';
import '../blocs/my_shifts_event.dart';
import '../blocs/my_shifts_state.dart';

/// Detailed view of one upcoming shift for a guard: time, alarm toggle, companions, and place link.
class ShiftDetailPage extends StatelessWidget {
  const ShiftDetailPage({super.key, required this.shiftId});
  final String shiftId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<MyShiftsBloc>()..add(const MyShiftsStarted()),
    child: _ShiftDetailView(shiftId: shiftId),
  );
}

class _ShiftDetailView extends StatelessWidget {
  const _ShiftDetailView({required this.shiftId});
  final String shiftId;

  static String _statusLabel(DateTime now, DateTime start, DateTime end) {
    if (!end.isAfter(now)) return 'Ended';
    if (!start.isAfter(now)) return 'On duty now';
    final diff = start.difference(now);
    final mins = diff.inMinutes;
    if (mins <= 1) return 'Starts in 1 min';
    if (mins < 60) return 'Starts in $mins min';
    final hours = diff.inHours;
    if (hours < 24) {
      final rem = mins % 60;
      return rem == 0 ? 'Starts in $hours h' : 'Starts in $hours h $rem min';
    }
    final days = diff.inDays;
    return days == 1 ? 'Starts in 1 day' : 'Starts in $days days';
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<MyShiftsBloc, MyShiftsState>(
    builder: (context, state) {
      if (state.loading) {
        return const AppPage(
          title: '',
          actions: [
            SyncChip(),
            SizedBox(width: AppSpacing.md),
          ],
          children: [SkeletonList()],
        );
      }
      final match = state.shifts
          .where((e) => e.shift.id == shiftId)
          .firstOrNull;
      if (match == null) {
        return const AppPage(
          title: 'Your shift',
          children: [
            SizedBox(
              height: 320,
              child: EmptyState(
                icon: Icons.event_busy_outlined,
                title: 'Shift not found',
                message: 'It may have been updated or removed.',
              ),
            ),
          ],
        );
      }
      final time = context.read<CommunityTime>();
      final now = sl.isRegistered<Clock>()
          ? sl<Clock>().now()
          : DateTime.now().toUtc();
      final alarm = state.settings;
      final lead = alarm?.leadMinutes ?? 10;
      final globalOn = alarm?.enabled ?? true;

      final isDark = Theme.of(context).brightness == Brightness.dark;
      final heroColor = isDark
          ? AppPalette.darkPrimarySoft
          : context.scheme.primary;
      final heroPillColor = isDark
          ? context.colors.accent.withAlpha(56)
          : AppPalette.primaryOnDark;
      final relLabel = time.relativeShiftLabel(
        now,
        match.shift.start,
        match.shift.end,
      );

      return AppPage(
        title: match.placeName,
        actions: const [
          SyncChip(),
          SizedBox(width: AppSpacing.md),
        ],
        children: [
          AppCard(
            color: heroColor,
            borderColor: isDark ? context.colors.accent.withAlpha(140) : null,
            borderRadius: AppRadius.xl,
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  relLabel == null
                      ? 'Your shift · ${time.day(match.shift.start)}'
                      : '$relLabel · ${time.day(match.shift.start)}',
                  style: context.text.titleMedium?.copyWith(
                    color: Colors.white.withAlpha(230),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Gap.xs,
                Text(
                  time.range(match.shift.start, match.shift.end),
                  style: context.text.headlineMedium?.copyWith(
                    fontSize: AppFont.display,
                    color: Colors.white,
                    height: 1.15,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Gap.sm,
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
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
                        _statusLabel(now, match.shift.start, match.shift.end),
                        style: context.text.bodySmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    if (match.shift.source == ShiftSource.manual)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(36),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          'Edited',
                          style: context.text.bodySmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          GroupedCard(
            children: [
              AppTile(
                leading: StatusIconCircle(
                  icon: match.alarmOn && globalOn
                      ? Icons.alarm_on_outlined
                      : Icons.alarm_off_outlined,
                  tone: match.alarmOn && globalOn ? Tone.accent : Tone.neutral,
                ),
                title: !globalOn
                    ? 'Alarms paused on this phone'
                    : (match.alarmOn ? 'Alarm on' : 'Alarm off'),
                subtitle: !globalOn
                    ? 'Turn on alarms in Account to ring before watch'
                    : (match.alarmOn
                          ? 'Rings $lead min before shift'
                          : 'Muted for this shift'),
                trailing: Switch(
                  value: match.alarmOn,
                  onChanged: (v) => context.read<MyShiftsBloc>().add(
                    MyShiftsShiftAlarmToggled(shiftId: match.shift.id, on: v),
                  ),
                ),
              ),
              if (state.alarmSetupIncomplete)
                AppTile(
                  leading: const StatusIconCircle(
                    icon: Icons.warning_amber_rounded,
                    tone: Tone.warning,
                  ),
                  title: 'Finish alarm setup',
                  subtitle: 'Allow permissions so Rond rings on time',
                  showChevron: true,
                  onTap: () async {
                    final bloc = context.read<MyShiftsBloc>();
                    await context.push('/alarm-guide');
                    if (context.mounted) {
                      bloc.add(const MyShiftsAlarmReadinessChecked());
                    }
                  },
                ),
            ],
          ),
          const SectionLabel('With you'),
          if (match.companions.isEmpty)
            AppCard(
              child: Text(
                'Watching solo on this shift.',
                style: context.text.bodyMedium?.copyWith(
                  color: context.colors.muted,
                ),
              ),
            )
          else
            GroupedCard(
              children: [
                for (final c in match.companions)
                  GuardTile(
                    name: c.displayName,
                    phone: c.phone,
                    dormant: !c.isActive,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                  ),
              ],
            ),
          OutlinedButton.icon(
            onPressed: () => context.push('/places/${match.shift.placeId}'),
            icon: const Icon(Icons.place_outlined),
            label: Text('View ${match.placeName}'),
          ),
        ],
      );
    },
  );
}
