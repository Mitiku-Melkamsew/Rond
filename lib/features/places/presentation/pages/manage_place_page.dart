import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../app/router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_tile.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/grouped_card.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../auth/domain/entities/permissions.dart';
import '../../../auth/presentation/blocs/auth_bloc.dart';
import '../../../auth/presentation/blocs/auth_state.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../../../sync/presentation/widgets/sync_chip.dart';
import '../blocs/manage_place_bloc.dart';
import '../blocs/manage_place_event.dart';
import '../blocs/manage_place_state.dart';
import '../widgets/place_actions_menu.dart';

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
              : _PlaceCta(
                  placeId: placeId,
                  slotsEmpty: slots.isEmpty,
                  generatedAny: summary.generatedAny,
                  uncoveredCount: summary.uncoveredCount,
                  firstGapNight: summary.firstGapNight,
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
                        '${slots.length} ${slots.length == 1 ? 'shift in rotation' : 'shifts in rotation'}',
                        tone: slots.isEmpty ? Tone.warning : Tone.neutral,
                      ),
                    ],
                  ),
                  Gap.sm,
                  Text(
                    coordinators.isEmpty
                        ? 'No coordinator assigned yet'
                        : 'Run by ${coordinators.join(', ')}',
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
                  'Add guards to this place before setting up the rotation.',
                  tone: Tone.accent,
                  icon: Icons.person_add_outlined,
                  trailing: TextButton(
                    onPressed: () =>
                        context.push('/manage/place/$placeId/members/add'),
                    child: const Text('Add guard'),
                  ),
                ),
              GroupedCard(
                children: [
                  AppTile(
                    title: 'Schedule',
                    subtitle: 'Nights, rotation, gaps, and shifts',
                    showChevron: true,
                    onTap: () =>
                        context.push('/manage/place/$placeId/schedule'),
                  ),
                  AppTile(
                    title: 'Members & guards',
                    subtitle:
                        '$guardCount guards · order, fixed shifts, coordinators',
                    showChevron: true,
                    onTap: () => context.push('/manage/place/$placeId/members'),
                  ),
                ],
              ),
              Text(
                summary.uncoveredCount == 0
                    ? (summary.generatedAny
                          ? 'All covered for the next 30 nights.'
                          : 'No nights created yet.')
                    : '${summary.uncoveredCount} ${summary.uncoveredCount == 1 ? 'time' : 'times'} with no guard in the next 30 nights.',
                style: context.text.bodySmall?.copyWith(
                  color: summary.uncoveredCount == 0
                      ? context.colors.muted
                      : context.colors.warning,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Contextual primary action: the next thing this place actually needs.
class _PlaceCta extends StatelessWidget {
  const _PlaceCta({
    required this.placeId,
    required this.slotsEmpty,
    required this.generatedAny,
    required this.uncoveredCount,
    this.firstGapNight,
  });

  final String placeId;
  final bool slotsEmpty;
  final bool generatedAny;
  final int uncoveredCount;
  final DateTime? firstGapNight;

  @override
  Widget build(BuildContext context) {
    if (slotsEmpty) {
      return OnlineBuilder(
        builder: (_, online) => FilledButton.icon(
          icon: const Icon(Icons.add),
          label: const Text('Set up rotation'),
          onPressed: online
              ? () => context.push('/manage/place/$placeId/rotation')
              : null,
        ),
      );
    }
    if (!generatedAny) {
      return OnlineBuilder(
        builder: (_, online) => FilledButton.icon(
          icon: const Icon(Icons.auto_fix_high_outlined),
          label: const Text('Create next 30 nights'),
          onPressed: online
              ? () => context.push('/manage/place/$placeId/rotation/preview')
              : null,
        ),
      );
    }
    if (uncoveredCount > 0) {
      return FilledButton.icon(
        icon: const Icon(Icons.build_outlined),
        label: Text(
          'Fix $uncoveredCount ${uncoveredCount == 1 ? 'gap' : 'gaps'}',
        ),
        onPressed: () =>
            context.push(placeScheduleRoute(placeId, firstGapNight)),
      );
    }
    return FilledButton.icon(
      icon: const Icon(Icons.calendar_today_outlined),
      label: const Text('View schedule'),
      onPressed: () => context.push('/manage/place/$placeId/schedule'),
    );
  }
}
