import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/clock/clock.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/widgets/app_account_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_tile.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../auth/presentation/blocs/auth_bloc.dart';
import '../../../auth/presentation/blocs/auth_state.dart';
import '../../../sync/presentation/blocs/sync_status_bloc.dart';
import '../../../sync/presentation/blocs/sync_status_event.dart';
import '../../../sync/presentation/widgets/sync_details_banner.dart';
import '../../../sync/presentation/widgets/sync_pill.dart';
import '../blocs/places_bloc.dart';
import '../blocs/places_event.dart';
import '../blocs/places_state.dart';
import '../widgets/guard_home_section.dart';
import '../widgets/place_duty_card.dart';

/// DUT-1: home screen. Guards see their hero watch card, availability, and places.
class PlacesPage extends StatelessWidget {
  const PlacesPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<PlacesBloc>()..add(const PlacesStarted()),
    child: const _PlacesView(),
  );
}

class _PlacesView extends StatefulWidget {
  const _PlacesView();

  @override
  State<_PlacesView> createState() => _PlacesViewState();
}

class _PlacesViewState extends State<_PlacesView> {
  final _syncBanner = SyncBannerController();

  @override
  void dispose() {
    _syncBanner.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final time = context.read<CommunityTime>();
    final now = sl.isRegistered<Clock>()
        ? sl<Clock>().now()
        : DateTime.now().toUtc();
    return BlocBuilder<PlacesBloc, PlacesState>(
      builder: (context, s) {
        final auth = context.watch<AuthBloc>().state;
        final me = auth is Authenticated ? auth.user : null;
        final canManage = me != null && me.canManageAnything;
        final isGeneralAdmin = me != null && me.isGeneralAdmin;

        final syncPill = SyncPill(expanded: true, controller: _syncBanner);
        final trailing = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (canManage) ...[
              IconButton(
                tooltip: "Tonight's timeline",
                onPressed: () => context.push('/manage/tonight'),
                icon: Icon(
                  Icons.view_timeline_outlined,
                  color: context.colors.muted,
                ),
              ),
              Gap.xs,
            ],
            const AppAccountButton(),
          ],
        );

        if (s.loading) {
          return AppPage(
            heading: AppStrings.tonight,
            headingSubtitle: time.day(now),
            headingMiddle: syncPill,
            headingTrailing: trailing,
            children: const [SkeletonList()],
          );
        }

        final home = s.guardHome;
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
        final newUpdatePlaceIds = {
          for (final change in s.shiftChanges)
            if (!change.seen && !change.forMe) change.placeId,
        };
        final showSectionLabel = onDutyNowPlaceId != null;
        final isUnavailable = me != null && me.isUnavailableAt(now);
        final unseenCount = s.unseenChanges.length;
        final c = context.colors;

        return AppPage(
          heading: AppStrings.tonight,
          headingSubtitle: time.day(now),
          headingMiddle: syncPill,
          headingTrailing: trailing,
          onRefresh: () async =>
              context.read<SyncStatusBloc>().add(const SyncRefreshRequested()),
          children: [
            SyncDetailsBanner(controller: _syncBanner),
            if (unseenCount > 0)
              AppCard(
                color: c.primarySoft,
                borderColor: c.primaryBorder,
                borderRadius: AppRadius.lg,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your schedule changed',
                            style: context.text.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$unseenCount ${unseenCount == 1 ? 'shift' : 'shifts'} updated. See what’s new.',
                            style: context.text.bodyMedium?.copyWith(
                              color: c.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Gap.md,
                    FilledButton(
                      onPressed: () => context.go('/my-shifts'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, AppSizes.pill),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                      ),
                      child: const Text('View'),
                    ),
                  ],
                ),
              ),
            if (isUnavailable)
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: c.warningSoft,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: c.warning.withAlpha(70)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.event_busy_outlined,
                          size: AppSizes.icon,
                          color: c.warning,
                        ),
                        Gap.sm,
                        Expanded(
                          child: Text(
                            'You’re unavailable',
                            style: context.text.titleMedium?.copyWith(
                              color: c.warning,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Gap.xs,
                    Text(
                      'Until ${time.day(me.unavailableUntil!)}. Your coordinator knows. You won’t get shifts until then.',
                      style: context.text.bodyMedium?.copyWith(
                        color: c.warning,
                      ),
                    ),
                    Gap.md,
                    FilledButton(
                      onPressed: () => context.push('/availability'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, AppSizes.pill),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                      ),
                      child: const Text('I’m available again'),
                    ),
                  ],
                ),
              ),
            if (home != null && !isUnavailable)
              GuardHomeSection(
                home,
                duties: s.places,
                hasNewUpdate:
                    today != null &&
                    newUpdatePlaceIds.contains(today.shift.placeId),
              ),
            if (me != null && !isUnavailable)
              AppCard(
                padding: EdgeInsets.zero,
                child: AppTile(
                  leading: Icon(
                    Icons.check_circle_outline_rounded,
                    color: c.success,
                    size: AppSizes.iconMedium,
                  ),
                  title: 'I’m available',
                  subtitle: 'Can’t make it? Tell your coordinator',
                  showChevron: true,
                  onTap: () => context.push('/availability'),
                ),
              ),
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
              for (final p in listedPlaces)
                PlaceDutyCard(
                  p,
                  canManage: me != null && me.canManagePlace(p.place.id),
                  hasNewUpdate: newUpdatePlaceIds.contains(p.place.id),
                ),
            ],
          ],
        );
      },
    );
  }
}
