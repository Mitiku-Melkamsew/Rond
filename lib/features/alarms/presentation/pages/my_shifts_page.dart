import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/skeleton_card.dart';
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
          icon: const Icon(Icons.account_circle_outlined),
        ),
        children: [
          if (alarm != null)
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        alarm.enabled
                            ? Icons.alarm_on_outlined
                            : Icons.alarm_off_outlined,
                        color: alarm.enabled
                            ? context.scheme.primary
                            : context.colors.muted,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          alarm.enabled
                              ? 'Alarms ring ${alarm.leadMinutes} min before watch'
                              : 'Alarms paused on this phone',
                          style: context.text.titleMedium,
                        ),
                      ),
                      DropdownButton<int>(
                        value:
                            [5, 10, 15, 30, 45, 60].contains(alarm.leadMinutes)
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
                    ],
                  ),
                  Row(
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
                ],
              ),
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
          if (shifts.isEmpty)
            const SizedBox(
              height: 320,
              child: EmptyState(
                icon: Icons.calendar_today_outlined,
                title: 'No upcoming shifts',
                message: 'Your shifts appear here once the schedule is made.',
              ),
            ),
          for (final s in shifts)
            AppCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.placeName, style: context.text.titleMedium),
                        Text(
                          time.dayRange(s.shift.start, s.shift.end),
                          style: context.text.bodyMedium?.copyWith(
                            color: context.colors.muted,
                          ),
                        ),
                        if (s.companions.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text.rich(
                              TextSpan(
                                text: 'With: ',
                                style: context.text.bodySmall?.copyWith(
                                  color: context.colors.muted,
                                ),
                                children: [
                                  for (
                                    var i = 0;
                                    i < s.companions.length;
                                    i++
                                  ) ...[
                                    if (i > 0) const TextSpan(text: ', '),
                                    TextSpan(
                                      text: s.companions[i].isActive
                                          ? s.companions[i].displayName
                                          : '${s.companions[i].displayName} (unavailable)',
                                      style: TextStyle(
                                        color: s.companions[i].isActive
                                            ? context.text.bodySmall?.color
                                            : context.colors.muted,
                                        decoration: s.companions[i].isActive
                                            ? null
                                            : TextDecoration.lineThrough,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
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
        ],
      );
    },
  );
}
