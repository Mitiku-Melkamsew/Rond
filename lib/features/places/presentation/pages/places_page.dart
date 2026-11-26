import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../auth/domain/entities/permissions.dart';
import '../../../auth/presentation/blocs/auth_bloc.dart';
import '../../../auth/presentation/blocs/auth_state.dart';
import '../../../sync/presentation/blocs/sync_status_bloc.dart';
import '../../../sync/presentation/blocs/sync_status_event.dart';
import '../../../sync/presentation/blocs/sync_status_state.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../../../sync/presentation/widgets/sync_chip.dart';
import '../blocs/places_bloc.dart';
import '../blocs/places_event.dart';
import '../blocs/places_state.dart';
import '../widgets/guard_home_section.dart';
import '../widgets/place_duty_card.dart';

/// DUT-1: home screen. Guards see their upcoming shifts, today's companions,
/// and other places on the same watch today, followed by all places on duty now.
class PlacesPage extends StatelessWidget {
  const PlacesPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<PlacesBloc>()..add(const PlacesStarted()),
    child: const _PlacesView(),
  );
}

class _PlacesView extends StatelessWidget {
  const _PlacesView();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    final canAddPlace =
        auth is Authenticated && sl<Permissions>().canManagePlaces(auth.user);

    return BlocBuilder<PlacesBloc, PlacesState>(
      builder: (context, s) {
        if (s.loading) {
          return const AppPage(
            heading: AppStrings.places,
            headingTrailing: SyncChip(),
            children: [SkeletonList()],
          );
        }
        final home = s.guardHome;
        return AppPage(
          heading: AppStrings.places,
          headingTrailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SyncChip(),
              IconButton(
                tooltip: 'Account',
                onPressed: () => context.push('/account'),
                icon: const Icon(Icons.account_circle_outlined),
              ),
            ],
          ),
          floatingActionButton: canAddPlace
              ? FloatingActionButton.extended(
                  onPressed: () => ensureOnline(context)
                      ? context.push('/manage/places/add')
                      : null,
                  icon: const Icon(Icons.add),
                  label: const Text('Add place'),
                )
              : null,
          onRefresh: () async =>
              context.read<SyncStatusBloc>().add(const SyncRefreshRequested()),
          children: [
            const _SyncFailedBanner(),
            if (home != null) GuardHomeSection(home),
            if (s.places.isEmpty)
              const SizedBox(
                height: 320,
                child: EmptyState(
                  icon: Icons.home_outlined,
                  title: AppStrings.noPlacesYet,
                  message: AppStrings.noPlacesHint,
                ),
              )
            else ...[
              if (home != null &&
                  (home.todayShift != null || home.upcomingShifts.isNotEmpty))
                const SectionLabel('All places right now'),
              for (final p in s.places) PlaceDutyCard(p),
            ],
          ],
        );
      },
    );
  }
}

class _SyncFailedBanner extends StatelessWidget {
  const _SyncFailedBanner();

  @override
  Widget build(BuildContext context) {
    final time = context.read<CommunityTime>();
    return BlocBuilder<SyncStatusBloc, SyncStatus>(
      builder: (context, s) {
        if (s.failure == null || !s.isOnline) return const SizedBox.shrink();
        final when = s.lastSyncedAt == null
            ? 'no earlier data'
            : 'data from ${time.clock(s.lastSyncedAt!)}';
        return InfoBanner(
          'Could not sync. Showing $when.',
          tone: Tone.danger,
          trailing: TextButton(
            onPressed: () => context.read<SyncStatusBloc>().add(
              const SyncRefreshRequested(),
            ),
            child: const Text('Try again'),
          ),
        );
      },
    );
  }
}
