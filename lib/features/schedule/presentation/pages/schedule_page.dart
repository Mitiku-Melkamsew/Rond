import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/time/time_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../sync/presentation/blocs/sync_status_bloc.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../../../sync/presentation/widgets/sync_chip.dart';
import '../../domain/entities/shift.dart';
import '../blocs/schedule_bloc.dart';
import '../blocs/schedule_event.dart';
import '../blocs/schedule_state.dart';
import '../widgets/shift_card.dart';

/// SHF-1..7: a place's schedule by night. Editing is online only.
class SchedulePage extends StatelessWidget {
  const SchedulePage({super.key, required this.placeId});
  final String placeId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<ScheduleBloc>()..add(ScheduleStarted(placeId)),
    child: _View(placeId: placeId),
  );
}

class _View extends StatelessWidget {
  const _View({required this.placeId});
  final String placeId;

  void _open(BuildContext context, Shift s) {
    if (!ensureOnline(context)) return;
    context.push('/manage/place/$placeId/shift/${s.id}');
  }

  @override
  Widget build(BuildContext context) {
    final time = context.read<CommunityTime>();
    return BlocBuilder<ScheduleBloc, ScheduleState>(
      builder: (context, s) {
        if (s.error != null) {
          return AppPage(
            title: 'Schedule',
            children: [InfoBanner(s.error!, tone: Tone.danger)],
          );
        }
        final view = s.view;
        if (s.loading || view == null) {
          return const AppPage(title: 'Schedule', children: [SkeletonList()]);
        }
        final bloc = context.read<ScheduleBloc>();
        final otherGaps = [
          for (final u in s.upcomingUncovered)
            if (u.night != s.night) u,
        ];
        return AppPage(
          title: '${s.place?.displayName ?? ''} schedule',
          actions: const [SyncChip(), SizedBox(width: 12)],
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Previous night',
                  onPressed: () => bloc.add(const ScheduleDaysMoved(-1)),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: s.night,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null && context.mounted) {
                        bloc.add(
                          ScheduleNightSelected(
                            DateTime.utc(picked.year, picked.month, picked.day),
                          ),
                        );
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            TimeFormatter.day(s.night),
                            textAlign: TextAlign.center,
                            style: context.text.titleLarge,
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 16,
                            color: context.colors.muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next night',
                  onPressed: () => bloc.add(const ScheduleDaysMoved(1)),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const OfflineBanner(),
            for (final gap in view.uncovered)
              InfoBanner(
                'No guard ${time.range(gap.start, gap.end)}',
                trailing: view.shifts.isEmpty
                    ? null
                    : TextButton(
                        onPressed: () {
                          final before =
                              view.shifts
                                  .where(
                                    (v) => !v.shift.start.isAfter(gap.start),
                                  )
                                  .lastOrNull ??
                              view.shifts.firstOrNull;
                          if (before != null) _open(context, before.shift);
                        },
                        child: const Text('Fix'),
                      ),
              ),
            if (otherGaps.isNotEmpty)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${otherGaps.length} uncovered ${otherGaps.length == 1 ? 'period' : 'periods'} in next 30 days',
                      style: context.text.titleMedium?.copyWith(
                        color: context.colors.warning,
                      ),
                    ),
                    for (final u in otherGaps.take(5))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(
                          '${TimeFormatter.day(u.night)} · ${time.range(u.range.start, u.range.end)}',
                        ),
                        trailing: Text(
                          u.shiftId != null ? 'Edit' : 'View',
                          style: context.text.bodyMedium?.copyWith(
                            color: context.scheme.primary,
                          ),
                        ),
                        onTap: () {
                          if (u.shiftId != null &&
                              context.read<SyncStatusBloc>().state.isOnline) {
                            context.push(
                              '/manage/place/$placeId/shift/${u.shiftId}',
                            );
                          } else {
                            bloc.add(ScheduleNightSelected(u.night));
                          }
                        },
                      ),
                  ],
                ),
              )
            else if (s.ungeneratedNights > 0 && view.shifts.isNotEmpty)
              InfoBanner(
                '${s.ungeneratedNights} upcoming ${s.ungeneratedNights == 1 ? 'night has' : 'nights have'} no schedule yet.',
                tone: Tone.accent,
                icon: Icons.calendar_month_outlined,
              ),
            if (view.shifts.isEmpty)
              SizedBox(
                height: 220,
                child: EmptyState(
                  icon: Icons.calendar_today_outlined,
                  title: 'No shifts for this night',
                  message: s.hasSlots
                      ? 'Tap Generate next 30 days below to schedule this place.'
                      : 'Set up slots in Rotation setup, then generate.',
                ),
              ),
            for (final v in view.shifts)
              ShiftCard(v, time, () => _open(context, v.shift)),
            OutlinedButton(
              onPressed: () => context.push('/manage/place/$placeId/rotation'),
              child: const Text('Rotation setup'),
            ),
            OnlineBuilder(
              builder: (_, online) => FilledButton(
                onPressed: online && s.hasSlots
                    ? () => context.push(
                        '/manage/place/$placeId/rotation/preview',
                      )
                    : null,
                child: const Text('Generate next 30 days'),
              ),
            ),
          ],
        );
      },
    );
  }
}
