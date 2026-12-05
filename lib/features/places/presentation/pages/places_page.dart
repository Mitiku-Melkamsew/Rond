import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/clock/clock.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/grouped_card.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../auth/presentation/blocs/auth_bloc.dart';
import '../../../auth/presentation/blocs/auth_state.dart';
import '../../../sync/presentation/blocs/sync_status_bloc.dart';
import '../../../sync/presentation/blocs/sync_status_event.dart';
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
    return BlocBuilder<PlacesBloc, PlacesState>(
      builder: (context, s) {
        final auth = context.watch<AuthBloc>().state;
        final canManage = auth is Authenticated && auth.user.canManageAnything;
        final isGeneralAdmin =
            auth is Authenticated && auth.user.isGeneralAdmin;
        if (s.loading) {
          return const AppPage(
            heading: AppStrings.tonight,
            children: [SkeletonList()],
          );
        }
        final home = s.guardHome;
        final now = sl.isRegistered<Clock>()
            ? sl<Clock>().now()
            : DateTime.now().toUtc();
        final today = home?.todayShift;
        final isOnDutyNow =
            today != null &&
            !today.shift.start.isAfter(now) &&
            today.shift.end.isAfter(now);
        final onDutyNowPlaceId = isOnDutyNow ? today.shift.placeId : null;
        final listedPlaces = [
          for (final p in s.places)
            if (p.place.id != onDutyNowPlaceId) p,
        ];
        final showSectionLabel = onDutyNowPlaceId != null;

        return AppPage(
          heading: AppStrings.tonight,
          headingTrailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (canManage)
                IconButton(
                  tooltip: "Tonight's timeline",
                  onPressed: () => context.push('/manage/tonight'),
                  icon: Icon(
                    Icons.view_timeline_outlined,
                    color: context.colors.muted,
                  ),
                ),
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
          onRefresh: () async =>
              context.read<SyncStatusBloc>().add(const SyncRefreshRequested()),
          children: [
            if (home != null) GuardHomeSection(home, duties: s.places),
            if (s.alarmSetupIncomplete &&
                home != null &&
                (home.todayShift != null || home.upcomingShifts.isNotEmpty))
              InfoBanner(
                'Alarm setup needed so Rond rings on time.',
                tone: Tone.warning,
                icon: Icons.alarm_outlined,
                trailing: TextButton(
                  onPressed: () async {
                    final bloc = context.read<PlacesBloc>();
                    await context.push('/alarm-guide');
                    if (context.mounted) {
                      bloc.add(const PlacesAlarmReadinessChecked());
                    }
                  },
                  child: const Text('Set up'),
                ),
              ),
            if (s.places.isEmpty && home?.todayShift == null)
              SizedBox(
                height: 320,
                child: EmptyState(
                  icon: Icons.nightlight_outlined,
                  title: AppStrings.noPlacesYet,
                  message: isGeneralAdmin
                      ? 'Add your first place in Manage.'
                      : canManage
                      ? 'Ask a general admin to add you to a place.'
                      : 'Ask your coordinator to add you to a place.',
                  action: isGeneralAdmin
                      ? TextButton(
                          onPressed: () => context.go('/manage'),
                          child: const Text('Go to Manage'),
                        )
                      : null,
                ),
              )
            else if (listedPlaces.isNotEmpty) ...[
              SectionLabel(
                showSectionLabel ? 'Other places' : 'All places right now',
              ),
              GroupedCard(
                children: [
                  for (final p in listedPlaces)
                    PlaceDutyRow(
                      p,
                      canManage:
                          auth is Authenticated &&
                          auth.user.canManagePlace(p.place.id),
                    ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}
