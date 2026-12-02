import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_tile.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/grouped_card.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../../core/widgets/status_icon_circle.dart';
import '../../../auth/domain/entities/permissions.dart';
import '../../../auth/presentation/blocs/auth_bloc.dart';
import '../../../auth/presentation/blocs/auth_state.dart';
import '../../../auth/presentation/widgets/role_gate.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../../../sync/presentation/widgets/sync_chip.dart';
import '../blocs/manage_dashboard_bloc.dart';
import '../blocs/manage_dashboard_event.dart';
import '../blocs/manage_dashboard_state.dart';

/// Clean dashboard for general admins and coordinators. Places appear once each;
/// tapping a place opens its full management hub (schedule, members, rotation, notices).
class ManagePage extends StatelessWidget {
  const ManagePage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    if (auth is! Authenticated) return const SizedBox.shrink();
    final user = auth.user;
    final perms = sl<Permissions>();
    final canAddPlace = perms.canManagePlaces(user);

    return BlocProvider(
      create: (_) =>
          sl<ManageDashboardBloc>()..add(const ManageDashboardStarted()),
      child: BlocBuilder<ManageDashboardBloc, ManageDashboardState>(
        builder: (context, s) {
          final managed = [
            for (final item in s.items)
              if (user.canManagePlace(item.place.id)) item,
          ];
          return AppPage(
            heading: AppStrings.manage,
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
            children: [
              const OfflineBanner(),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (user.isGeneralAdmin)
                    const StatusChip('General admin', tone: Tone.accent),
                  if (user.coordinatorPlaceIds.isNotEmpty)
                    const StatusChip('Coordinator'),
                ],
              ),
              RoleGate(
                allowed: (p, u) => p.canManageUsers(u),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SectionLabel('General admin'),
                    const SizedBox(height: 8),
                    GroupedCard(
                      children: [
                        AppTile(
                          leading: const StatusIconCircle(
                            icon: Icons.people_outline,
                            tone: Tone.accent,
                          ),
                          title: 'Users',
                          subtitle:
                              'Add guards & coordinators, reset passwords',
                          showChevron: true,
                          onTap: () => context.push('/manage/users'),
                        ),
                        AppTile(
                          leading: const StatusIconCircle(
                            icon: Icons.schedule_outlined,
                            tone: Tone.accent,
                          ),
                          title: 'Community time zone',
                          subtitle: 'Set shared time zone for shifts & alarms',
                          showChevron: true,
                          onTap: () => context.push('/manage/time-zone'),
                        ),
                        AppTile(
                          leading: const StatusIconCircle(
                            icon: Icons.campaign_outlined,
                            tone: Tone.accent,
                          ),
                          title: 'Post announcement',
                          subtitle: 'Broadcast notice to all places',
                          showChevron: true,
                          onTap: () => context.push('/announcement/edit'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  Expanded(child: SectionLabel('Places (${managed.length})')),
                  if (canAddPlace)
                    TextButton.icon(
                      onPressed: () => ensureOnline(context)
                          ? context.push('/manage/places/add')
                          : null,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add place'),
                    ),
                ],
              ),
              if (s.loading)
                const SkeletonList()
              else if (managed.isEmpty)
                SizedBox(
                  height: 220,
                  child: EmptyState(
                    icon: Icons.home_outlined,
                    title: 'No places yet',
                    message: canAddPlace
                        ? 'Tap Add place to create your first watch location.'
                        : 'Ask a general admin to assign you to a place.',
                  ),
                )
              else
                GroupedCard(
                  children: [
                    for (final item in managed)
                      AppTile(
                        title: item.place.displayName,
                        subtitle:
                            '${item.slotCount} ${item.slotCount == 1 ? 'shift' : 'shifts'} · '
                            '${item.coordinators.isEmpty ? 'No coordinator yet' : 'Coordinator: ${item.coordinators.map((c) => c.displayName).join(', ')}'}',
                        subtitleTone: item.coordinators.isEmpty
                            ? Tone.warning
                            : null,
                        showChevron: true,
                        onTap: () =>
                            context.push('/manage/place/${item.place.id}'),
                      ),
                  ],
                ),
              const SectionLabel('Settings & alarms'),
              GroupedCard(
                children: [
                  AppTile(
                    leading: const StatusIconCircle(
                      icon: Icons.account_circle_outlined,
                      tone: Tone.accent,
                    ),
                    title: 'Account',
                    subtitle: 'Name, phone, and password',
                    showChevron: true,
                    onTap: () => context.push('/account'),
                  ),
                  AppTile(
                    leading: const StatusIconCircle(
                      icon: Icons.alarm_outlined,
                      tone: Tone.accent,
                    ),
                    title: 'Alarms checklist',
                    subtitle:
                        'Ensure alarms ring reliably after app is cleared',
                    showChevron: true,
                    onTap: () => context.push('/alarm-guide'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
