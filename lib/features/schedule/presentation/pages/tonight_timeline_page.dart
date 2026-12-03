import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../app/router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/dashed_card.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/guard_tile.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../auth/presentation/blocs/auth_bloc.dart';
import '../../../auth/presentation/blocs/auth_state.dart';
import '../../../sync/presentation/widgets/sync_chip.dart';
import '../../domain/entities/tonight_timeline_entry.dart';
import '../blocs/tonight_timeline_bloc.dart';
import '../blocs/tonight_timeline_event.dart';
import '../blocs/tonight_timeline_state.dart';
import '../widgets/shift_card.dart';

/// Cross-place chronological tonight view for coordinators and general admins.
class TonightTimelinePage extends StatelessWidget {
  const TonightTimelinePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<TonightTimelineBloc>()..add(const TonightTimelineStarted()),
    child: const _View(),
  );
}

class _View extends StatelessWidget {
  const _View();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    final user = auth is Authenticated ? auth.user : null;
    final time = context.read<CommunityTime>();

    return BlocBuilder<TonightTimelineBloc, TonightTimelineState>(
      builder: (context, s) {
        if (s.loading) {
          return const AppPage(
            title: "Tonight's timeline",
            actions: [SyncChip()],
            children: [SkeletonList()],
          );
        }
        final visible = [
          for (final e in s.entries)
            if (user == null || user.canManagePlace(e.place.id)) e,
        ];
        final gapCount = visible.where((e) => e.isGap).length;

        return AppPage(
          title: "Tonight's timeline",
          actions: const [
            SyncChip(),
            SizedBox(width: AppSpacing.md),
          ],
          children: [
            if (visible.isNotEmpty)
              Text(
                gapCount > 0
                    ? '${visible.length} watches across places · $gapCount ${gapCount == 1 ? 'gap' : 'gaps'}'
                    : '${visible.length} watches across places · all covered',
                style: context.text.bodyMedium?.copyWith(
                  color: gapCount > 0
                      ? context.colors.warning
                      : context.colors.muted,
                ),
              ),
            if (visible.isEmpty)
              const SizedBox(
                height: 280,
                child: EmptyState(
                  icon: Icons.timeline_outlined,
                  title: 'No watches tonight',
                  message: 'Create nights on a place schedule to see tonight here.',
                ),
              )
            else
              for (final entry in visible)
                _TimelineRow(entry: entry, time: time),
          ],
        );
      },
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.entry, required this.time});
  final TonightTimelineEntry entry;
  final CommunityTime time;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 56,
          child: TimeRailStamp(utc: entry.start, time: time),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: entry.isGap
              ? DashedCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.place.displayName,
                              style: context.text.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Nobody · ${time.range(entry.start, entry.end)}',
                              style: context.text.bodySmall?.copyWith(
                                color: context.colors.danger,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.push(
                          placeScheduleRoute(entry.place.id, entry.night),
                        ),
                        child: const Text('Fix'),
                      ),
                    ],
                  ),
                )
              : AppCard(
                  onTap: () => context.push(
                    placeScheduleRoute(entry.place.id, entry.night),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              entry.place.displayName,
                              style: context.text.titleMedium,
                            ),
                          ),
                          if (entry.isCurrent)
                            const StatusChip('On duty', tone: Tone.success),
                          if (entry.isCurrent && entry.isManual)
                            const SizedBox(width: AppSpacing.xs),
                          if (entry.isManual)
                            const StatusChip('Edited', tone: Tone.accent),
                        ],
                      ),
                      Gap.xs,
                      Text(
                        time.range(entry.start, entry.end),
                        style: context.text.bodySmall?.copyWith(
                          color: context.colors.muted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Gap.xs,
                      for (final g in entry.guards)
                        GuardTile(
                          name: g.displayName,
                          phone: g.phone,
                          dormant: !g.isActive,
                          padding: const EdgeInsets.symmetric(vertical: 4),
                        ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}
