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
import '../../../../core/widgets/grouped_card.dart';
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

/// DUT-1: home screen. Guards see their hero watch card, Call next, and Other places.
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
        final todayPlaceId = home?.todayShift?.shift.placeId;
        final listedPlaces = [
          for (final p in s.places)
            if (p.place.id != todayPlaceId) p,
        ];
        final showSectionLabel = home?.todayShift != null;

        return AppPage(
          heading: AppStrings.places,
          headingTrailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SyncChip(),
              IconButton(
                tooltip: 'Account',
                onPressed: () => context.push('/account'),
                icon: Icon(
                  Icons.account_circle_outlined,
                  color: context.colors.muted,
                ),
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
            if (home != null) GuardHomeSection(home, duties: s.places),
            if (s.places.isEmpty && home?.todayShift == null)
              const SizedBox(
                height: 320,
                child: EmptyState(
                  icon: Icons.home_outlined,
                  title: AppStrings.noPlacesYet,
                  message: AppStrings.noPlacesHint,
                ),
              )
            else if (listedPlaces.isNotEmpty) ...[
              SectionLabel(
                showSectionLabel ? 'Other places' : 'All places right now',
              ),
              GroupedCard(
                children: [for (final p in listedPlaces) PlaceDutyRow(p)],
              ),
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
          'Could not refresh ($when). Tap Updated above to retry.',
          tone: Tone.danger,
        );
      },
    );
  }
}
