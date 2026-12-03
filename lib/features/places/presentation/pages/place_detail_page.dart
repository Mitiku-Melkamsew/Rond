import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../app/router.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/text/name_casing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/time/time_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/grouped_card.dart';
import '../../../../core/widgets/guard_tile.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../auth/domain/entities/permissions.dart';
import '../../../auth/presentation/blocs/auth_bloc.dart';
import '../../../auth/presentation/blocs/auth_state.dart';
import '../../../sync/presentation/blocs/sync_status_bloc.dart';
import '../../../sync/presentation/blocs/sync_status_event.dart';
import '../../../sync/presentation/widgets/sync_chip.dart';
import '../../domain/entities/place_duty.dart';
import '../blocs/place_detail_bloc.dart';
import '../blocs/place_detail_event.dart';
import '../blocs/place_detail_state.dart';

/// DUT-2, CAL-2: on-duty guards, next shift with inline Call buttons,
/// manager gap health, and latest announcements.
class PlaceDetailPage extends StatelessWidget {
  const PlaceDetailPage({super.key, required this.placeId});
  final String placeId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<PlaceDetailBloc>()..add(PlaceDetailStarted(placeId)),
    child: _PlaceDetailView(placeId: placeId),
  );
}

class _PlaceDetailView extends StatelessWidget {
  const _PlaceDetailView({required this.placeId});
  final String placeId;

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<PlaceDetailBloc, PlaceDetailState>(
    builder: (context, s) {
      if (s.loading || s.data == null) {
        return const AppPage(
          title: '',
          actions: [SyncChip()],
          children: [SkeletonList()],
        );
      }
      final data = s.data!;
      final duty = data.duty;
      if (duty == null) {
        return const AppPage(
          title: '',
          children: [
            SizedBox(
              height: 320,
              child: EmptyState(
                icon: Icons.location_off_outlined,
                title: 'Place not found',
                message: 'It may have been removed in the latest sync.',
              ),
            ),
          ],
        );
      }
      final time = context.read<CommunityTime>();
      final auth = context.watch<AuthBloc>().state;
      final canManage =
          auth is Authenticated &&
          sl<Permissions>().canEditRotation(auth.user, placeId);

      GuardTile tile(DutyGuard g, {bool withTime = true}) => GuardTile(
        name: g.user.displayName,
        phone: g.user.phone,
        subtitle: withTime ? time.range(g.shift.start, g.shift.end) : null,
        badge: g.fromPlace == null
            ? null
            : 'from ${NameCasing.titleCase(g.fromPlace!)}',
        dormant: !g.user.isActive,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
      );

      final latestNews = data.announcements.take(2).toList();
      final gapNight = data.firstGapNight;
      final gapRange = data.firstGapRange;

      return AppPage(
        title: duty.place.displayName,
        actions: [
          if (canManage)
            TextButton.icon(
              onPressed: () => context.push('/manage/place/$placeId'),
              icon: const Icon(Icons.tune, size: 18),
              label: const Text('Manage place'),
            ),
          const SyncChip(),
          const SizedBox(width: AppSpacing.md),
        ],
        bottom: !canManage
            ? null
            : FilledButton.icon(
                icon: const Icon(Icons.tune),
                label: const Text('Manage this place'),
                onPressed: () => context.push('/manage/place/$placeId'),
              ),
        onRefresh: () async =>
            context.read<SyncStatusBloc>().add(const SyncRefreshRequested()),
        children: [
          if (canManage && data.uncoveredCount > 0 && gapNight != null)
            InfoBanner(
              gapRange == null
                  ? '${data.uncoveredCount} ${data.uncoveredCount == 1 ? 'gap' : 'gaps'} in the next 30 nights'
                  : 'Next gap: ${TimeFormatter.day(gapNight)} · ${time.range(gapRange.start, gapRange.end)}',
              tone: Tone.warning,
              icon: Icons.warning_amber_outlined,
              trailing: TextButton(
                onPressed: () =>
                    context.push(placeScheduleRoute(placeId, gapNight)),
                child: const Text('Fix'),
              ),
            )
          else if (canManage && data.hasGeneratedSchedule)
            Text(
              'All covered for 30 nights',
              style: context.text.bodySmall?.copyWith(
                color: context.colors.muted,
              ),
            ),
          const SectionLabel(AppStrings.onDutyNow),
          if (duty.onDuty.isEmpty)
            AppCard(
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: duty.offDuty
                          ? context.colors.muted
                          : context.colors.danger,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Text(
                    duty.offDuty ? 'Off duty' : AppStrings.noGuardOnDuty,
                    style: context.text.titleMedium?.copyWith(
                      color: duty.offDuty
                          ? context.colors.muted
                          : context.colors.danger,
                    ),
                  ),
                ],
              ),
            )
          else
            GroupedCard(children: [for (final g in duty.onDuty) tile(g)]),
          if (duty.nextShift != null) ...[
            SectionLabel(
              'Next shift · ${time.range(duty.nextShift!.start, duty.nextShift!.end)}',
            ),
            GroupedCard(
              children: [
                for (final g in duty.nextGuards) tile(g, withTime: false),
              ],
            ),
          ],
          if (latestNews.isNotEmpty) ...[
            Row(
              children: [
                const Expanded(child: SectionLabel(AppStrings.news)),
                TextButton(
                  onPressed: () => context.go('/news'),
                  child: const Text('See all in News'),
                ),
              ],
            ),
            for (final a in latestNews)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.title, style: context.text.titleMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      a.body,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodyMedium?.copyWith(
                        color: context.colors.muted,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      );
    },
  );
}
