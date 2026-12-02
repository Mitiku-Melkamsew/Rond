import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_tile.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/grouped_card.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../../core/widgets/status_icon_circle.dart';
import '../../../auth/domain/entities/permissions.dart';
import '../../../auth/presentation/blocs/auth_bloc.dart';
import '../../../auth/presentation/blocs/auth_state.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../../../sync/presentation/widgets/sync_chip.dart';
import '../blocs/manage_place_bloc.dart';
import '../blocs/manage_place_event.dart';
import '../blocs/manage_place_state.dart';
import '../widgets/place_actions_menu.dart';
import '../widgets/slot_labels.dart';

/// Unified hub for managing one place: members, slots, rotation, schedule, and announcements.
class ManagePlacePage extends StatelessWidget {
  const ManagePlacePage({super.key, required this.placeId});
  final String placeId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<ManagePlaceBloc>()..add(ManagePlaceStarted(placeId)),
    child: _ManagePlaceView(placeId: placeId),
  );
}

class _ManagePlaceView extends StatelessWidget {
  const _ManagePlaceView({required this.placeId});
  final String placeId;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    final canManagePlaceMeta =
        auth is Authenticated && sl<Permissions>().canManagePlaces(auth.user);
    final canManageThisPlace =
        auth is Authenticated &&
        sl<Permissions>().canManagePlace(auth.user, placeId);

    return BlocConsumer<ManagePlaceBloc, ManagePlaceState>(
      listener: (context, s) {
        if (s.deleted) {
          context.pop();
          return;
        }
        if (s.error != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(s.error!),
              backgroundColor: context.colors.danger,
            ),
          );
          context.read<ManagePlaceBloc>().add(
            const ManagePlaceFeedbackCleared(),
          );
        }
      },
      builder: (context, s) {
        if (s.loading) {
          return const AppPage(
            title: 'Place',
            actions: [SyncChip()],
            children: [SkeletonList()],
          );
        }
        final summary = s.summary;
        if (summary == null) {
          return const AppPage(
            title: 'Place',
            children: [Text('Place not found')],
          );
        }
        final place = summary.place;
        final slots = summary.slots;
        final guardCount = summary.guardCount;
        final coordinators = summary.coordinators;

        return AppPage(
          title: place.displayName,
          actions: [
            const SyncChip(),
            if (canManagePlaceMeta)
              PlaceActionsMenu(
                place: place,
                onRename: (name) => context.read<ManagePlaceBloc>().add(
                  ManagePlaceRenamed(placeId: place.id, name: name),
                ),
                onDelete: () => context.read<ManagePlaceBloc>().add(
                  ManagePlaceDeleted(place.id),
                ),
              ),
          ],
          bottom: !canManageThisPlace
              ? null
              : OnlineBuilder(
                  builder: (_, online) => FilledButton.icon(
                    icon: const Icon(Icons.auto_fix_high_outlined),
                    label: Text(
                      summary.generatedAny
                          ? 'Generate next 30 days'
                          : 'Set up default schedule',
                    ),
                    onPressed: online && slots.isNotEmpty
                        ? () => context.push(
                            summary.generatedAny
                                ? '/manage/place/$placeId/rotation/preview'
                                : '/manage/place/$placeId/rotation',
                          )
                        : null,
                  ),
                ),
          children: [
            const OfflineBanner(),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      StatusChip(
                        '$guardCount ${guardCount == 1 ? 'guard' : 'guards'}',
                        tone: guardCount == 0 ? Tone.warning : Tone.success,
                      ),
                      StatusChip(
                        '${slots.length} ${slots.length == 1 ? 'default shift' : 'default shifts'}',
                        tone: slots.isEmpty ? Tone.warning : Tone.neutral,
                      ),
                    ],
                  ),
                  Gap.sm,
                  Text(
                    coordinators.isEmpty
                        ? 'No coordinator assigned yet'
                        : 'Coordinator: ${coordinators.join(', ')}',
                    style: context.text.bodyMedium?.copyWith(
                      color: coordinators.isEmpty
                          ? context.colors.warning
                          : context.colors.muted,
                    ),
                  ),
                ],
              ),
            ),
            if (!canManageThisPlace)
              const InfoBanner(
                'You do not have management access for this place.',
                tone: Tone.danger,
              )
            else ...[
              if (guardCount == 0)
                InfoBanner(
                  'Add guards to this place before generating the rotation.',
                  tone: Tone.accent,
                  icon: Icons.person_add_outlined,
                  trailing: TextButton(
                    onPressed: () =>
                        context.push('/manage/place/$placeId/members/add'),
                    child: const Text('Add guard'),
                  ),
                )
              else if (slots.isNotEmpty && !summary.generatedAny)
                const InfoBanner(
                  'No upcoming shifts generated yet. Tap Generate next 30 days below.',
                  tone: Tone.accent,
                  icon: Icons.calendar_month_outlined,
                )
              else if (summary.uncoveredCount > 0)
                InfoBanner(
                  '${summary.uncoveredCount} uncovered ${summary.uncoveredCount == 1 ? 'period' : 'periods'} in next 30 days.',
                  tone: Tone.warning,
                  trailing: TextButton(
                    onPressed: () =>
                        context.push('/manage/place/$placeId/schedule'),
                    child: const Text('View'),
                  ),
                ),
              GroupedCard(
                children: [
                  AppTile(
                    leading: const StatusIconCircle(
                      icon: Icons.calendar_today_outlined,
                      tone: Tone.accent,
                    ),
                    title: 'Schedule & shifts',
                    subtitle: 'View night by night, fix gaps, edit shifts',
                    showChevron: true,
                    onTap: () =>
                        context.push('/manage/place/$placeId/schedule'),
                  ),
                  AppTile(
                    leading: const StatusIconCircle(
                      icon: Icons.groups_outlined,
                      tone: Tone.accent,
                    ),
                    title: 'Members & guards',
                    subtitle:
                        '$guardCount guards · order, fixed shifts, coordinators',
                    showChevron: true,
                    onTap: () => context.push('/manage/place/$placeId/members'),
                  ),
                  AppTile(
                    leading: const StatusIconCircle(
                      icon: Icons.loop_outlined,
                      tone: Tone.accent,
                    ),
                    title: 'Default schedule',
                    subtitle: slots.isEmpty
                        ? 'Set default nightly shifts'
                        : '${slots.length} shifts (${slots.map(slotLabel).take(2).join(' · ')}${slots.length > 2 ? '…' : ''})',
                    showChevron: true,
                    onTap: () =>
                        context.push('/manage/place/$placeId/rotation'),
                  ),
                  AppTile(
                    leading: const StatusIconCircle(
                      icon: Icons.campaign_outlined,
                      tone: Tone.accent,
                    ),
                    title: 'Post announcement',
                    subtitle: 'Send a notice to guards of ${place.displayName}',
                    showChevron: true,
                    onTap: () =>
                        context.push('/manage/place/$placeId/announcement'),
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
