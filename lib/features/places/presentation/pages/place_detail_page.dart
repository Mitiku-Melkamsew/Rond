import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/text/name_casing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/guard_tile.dart';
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

/// DUT-2, CAL-2: on-duty guards, next shift, "Call next shift", and announcements.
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
      );

      return AppPage(
        title: duty.place.displayName,
        actions: [
          if (canManage)
            TextButton.icon(
              onPressed: () => context.push('/manage/place/$placeId'),
              icon: const Icon(Icons.tune),
              label: const Text('Manage'),
            ),
          const SyncChip(),
          const SizedBox(width: AppSpacing.md),
        ],
        onRefresh: () async =>
            context.read<SyncStatusBloc>().add(const SyncRefreshRequested()),
        children: [
          const SectionLabel(AppStrings.onDutyNow),
          AppCard(
            child: duty.onDuty.isEmpty
                ? Text(
                    duty.offDuty ? 'Off duty' : AppStrings.noGuardOnDuty,
                    style: context.text.titleMedium?.copyWith(
                      color: duty.offDuty
                          ? context.colors.muted
                          : context.colors.danger,
                    ),
                  )
                : Column(children: [for (final g in duty.onDuty) tile(g)]),
          ),
          if (duty.nextShift != null) ...[
            SectionLabel(
              '${AppStrings.nextShift} · ${time.range(duty.nextShift!.start, duty.nextShift!.end)}',
            ),
            AppCard(
              child: Column(
                children: [
                  for (final g in duty.nextGuards) tile(g, withTime: false),
                ],
              ),
            ),
            if (duty.nextGuards.isNotEmpty)
              OutlinedButton.icon(
                icon: const Icon(Icons.phone),
                label: const Text(AppStrings.callNextShift),
                onPressed: () => _showNextGuards(context, duty, tile),
              ),
          ],
          if (data.announcements.isNotEmpty) ...[
            const SectionLabel(AppStrings.announcements),
            for (final a in data.announcements)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.title, style: context.text.titleMedium),
                    Text(
                      a.body,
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

  void _showNextGuards(
    BuildContext context,
    PlaceDuty duty,
    GuardTile Function(DutyGuard, {bool withTime}) tile,
  ) {
    final time = context.read<CommunityTime>();
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${AppStrings.nextShift} · ${time.range(duty.nextShift!.start, duty.nextShift!.end)}',
              style: context.text.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            for (final g in duty.nextGuards) tile(g, withTime: false),
          ],
        ),
      ),
    );
  }
}
