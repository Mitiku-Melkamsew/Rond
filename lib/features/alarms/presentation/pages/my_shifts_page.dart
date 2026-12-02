import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/time/time_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_tile.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/grouped_card.dart';
import '../../../../core/widgets/guard_avatar.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../../core/widgets/status_icon_circle.dart';
import '../../../../core/widgets/time_pickers.dart';
import '../../domain/entities/offline_alarm_override.dart';
import '../blocs/my_shifts_bloc.dart';
import '../blocs/my_shifts_event.dart';
import '../blocs/my_shifts_state.dart';

/// MYS-1: my upcoming shifts across all places, with an alarm switch for each (ALM-4).
class MyShiftsPage extends StatelessWidget {
  const MyShiftsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<MyShiftsBloc>()..add(const MyShiftsStarted()),
    child: const _MyShiftsView(),
  );
}

class _MyShiftsView extends StatelessWidget {
  const _MyShiftsView();

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<MyShiftsBloc, MyShiftsState>(
    builder: (context, state) {
      if (state.loading) {
        return const AppPage(
          heading: AppStrings.myShifts,
          children: [SkeletonList()],
        );
      }
      final time = context.read<CommunityTime>();
      final alarm = state.settings;
      final shifts = state.shifts;
      return AppPage(
        heading: AppStrings.myShifts,
        headingTrailing: IconButton(
          tooltip: 'Account',
          onPressed: () => context.push('/account'),
          icon: Icon(
            Icons.account_circle_outlined,
            color: context.colors.muted,
          ),
        ),
        children: [
          if (alarm != null)
            GroupedCard(
              children: [
                AppTile(
                  leading: StatusIconCircle(
                    icon: alarm.enabled
                        ? Icons.alarm_on_outlined
                        : Icons.alarm_off_outlined,
                    tone: alarm.enabled ? Tone.accent : Tone.neutral,
                  ),
                  title: alarm.enabled
                      ? 'Alarms ring ${alarm.leadMinutes} min before watch'
                      : 'Alarms paused on this phone',
                  trailing: DropdownButton<int>(
                    value: [5, 10, 15, 30, 45, 60].contains(alarm.leadMinutes)
                        ? alarm.leadMinutes
                        : 10,
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final m in [5, 10, 15, 30, 45, 60])
                        DropdownMenuItem(value: m, child: Text('$m min')),
                    ],
                    onChanged: (m) {
                      if (m != null) {
                        context.read<MyShiftsBloc>().add(
                          MyShiftsLeadMinutesChanged(m),
                        );
                      }
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton.icon(
                        onPressed: () => context.push('/alarm-guide'),
                        icon: const Icon(Icons.tune, size: 18),
                        label: const Text('Alarm setup'),
                      ),
                      TextButton(
                        onPressed: () => context.read<MyShiftsBloc>().add(
                          MyShiftsGlobalToggled(!alarm.enabled),
                        ),
                        child: Text(alarm.enabled ? 'Turn off' : 'Turn on'),
                      ),
                    ],
                  ),
                ),
              ],
            )
          else
            InfoBanner(
              'Make sure your phone lets Rond ring alarms.',
              tone: Tone.accent,
              icon: Icons.alarm,
              trailing: TextButton(
                onPressed: () => context.push('/alarm-guide'),
                child: const Text('Set up'),
              ),
            ),
          if (state.overrides.isNotEmpty) ...[
            const SectionLabel('Offline alarms (until next sync)'),
            GroupedCard(
              children: [
                for (final o in state.overrides)
                  AppTile(
                    leading: const StatusIconCircle(
                      icon: Icons.alarm_add_outlined,
                      tone: Tone.accent,
                    ),
                    title: o.placeName,
                    subtitle: o.end == null
                        ? time.dayRange(o.start, o.start)
                        : time.dayRange(o.start, o.end!),
                    badge: o.clearOnSync ? 'Until sync' : 'Saved locally',
                    trailing: IconButton(
                      tooltip: 'Remove offline alarm',
                      icon: Icon(
                        Icons.delete_outline,
                        color: context.colors.danger,
                      ),
                      onPressed: () => context.read<MyShiftsBloc>().add(
                        MyShiftsOfflineAlarmDeleted(o.id),
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (shifts.isEmpty && state.overrides.isEmpty)
            const SizedBox(
              height: 280,
              child: EmptyState(
                icon: Icons.calendar_today_outlined,
                title: 'No upcoming shifts',
                message: 'Your shifts appear here once the schedule is made.',
              ),
            ),
          for (final s in shifts)
            AppCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              onTap: () => context.push('/my-shifts/${s.shift.id}'),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.placeName, style: context.text.titleMedium),
                        const SizedBox(height: 2),
                        Text(
                          time.dayRange(s.shift.start, s.shift.end),
                          style: context.text.bodyMedium?.copyWith(
                            color: context.colors.muted,
                          ),
                        ),
                        if (s.companions.isNotEmpty) ...[
                          Gap.sm,
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              for (final c in s.companions)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    GuardAvatar(name: c.displayName, size: 22),
                                    const SizedBox(width: 6),
                                    Text(
                                      c.isActive
                                          ? c.displayName
                                          : '${c.displayName} (unavailable)',
                                      style: context.text.bodySmall?.copyWith(
                                        color: c.isActive
                                            ? context.scheme.onSurface
                                            : context.colors.muted,
                                        decoration: c.isActive
                                            ? null
                                            : TextDecoration.lineThrough,
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      Text(
                        'Alarm',
                        style: context.text.bodySmall?.copyWith(
                          color: context.colors.muted,
                        ),
                      ),
                      Switch(
                        value: s.alarmOn,
                        onChanged: (v) => context.read<MyShiftsBloc>().add(
                          MyShiftsShiftAlarmToggled(shiftId: s.shift.id, on: v),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          OutlinedButton.icon(
            onPressed: () => _showOfflineAlarmSheet(context, time),
            icon: const Icon(Icons.alarm_add_outlined),
            label: const Text('Add offline alarm (until sync)'),
          ),
        ],
      );
    },
  );

  Future<void> _showOfflineAlarmSheet(
    BuildContext context,
    CommunityTime time,
  ) async {
    final bloc = context.read<MyShiftsBloc>();
    final nowLocal = time.toLocal(DateTime.now().toUtc());
    var pickedDate = DateTime.utc(nowLocal.year, nowLocal.month, nowLocal.day);
    var pickedTime = const TimeOfDay(hour: 3, minute: 0);
    final placeCtrl = TextEditingController();

    final created = await showModalBottomSheet<OfflineAlarmOverride>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final startUtc = time.instantFor(
            nightDate: pickedDate,
            timeOfDay: Duration(
              hours: pickedTime.hour,
              minutes: pickedTime.minute,
            ),
            dayOffset: 0,
          );
          final startLocal = time.toLocal(startUtc);
          return AppSheet(
            title: 'Offline alarm',
            subtitle: 'Active locally until you sync again.',
            children: [
              AppTextField(
                label: 'Place or note',
                hint: 'e.g. North Gate',
                controller: placeCtrl,
              ),
              Gap.sm,
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final d = await showAppDatePicker(
                          ctx,
                          initialDate: pickedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                        );
                        if (d != null) {
                          setState(
                            () => pickedDate = DateTime.utc(
                              d.year,
                              d.month,
                              d.day,
                            ),
                          );
                        }
                      },
                      child: Text(TimeFormatter.day(startLocal)),
                    ),
                  ),
                  Gap.sm,
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final t = await showAppTimePicker(
                          ctx,
                          initialTime: pickedTime,
                        );
                        if (t != null) setState(() => pickedTime = t);
                      },
                      child: Text(TimeFormatter.time(startLocal)),
                    ),
                  ),
                ],
              ),
              Gap.lg,
              FilledButton(
                onPressed: () {
                  final label = placeCtrl.text.trim();
                  Navigator.pop(
                    ctx,
                    OfflineAlarmOverride(
                      id: 'offline-${DateTime.now().microsecondsSinceEpoch}',
                      placeName: label.isEmpty ? 'Offline watch' : label,
                      start: startUtc,
                    ),
                  );
                },
                child: const Text('Set offline alarm'),
              ),
            ],
          );
        },
      ),
    );
    placeCtrl.dispose();
    if (created != null) {
      bloc.add(MyShiftsOfflineAlarmSaved(created));
    }
  }
}
