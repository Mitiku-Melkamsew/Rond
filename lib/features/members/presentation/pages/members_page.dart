import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/guard_avatar.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../auth/domain/entities/permissions.dart';
import '../../../auth/presentation/blocs/auth_bloc.dart';
import '../../../auth/presentation/blocs/auth_state.dart';
import '../../../places/presentation/widgets/slot_labels.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../../domain/entities/member_item.dart';
import '../blocs/members_bloc.dart';
import '../blocs/members_event.dart';
import '../blocs/members_state.dart';

/// MEM-1..3: guards, rotation order, fixed slots, coordinators.
class MembersPage extends StatelessWidget {
  const MembersPage({super.key, required this.placeId});
  final String placeId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<MembersBloc>()..add(MembersStarted(placeId)),
    child: _MembersView(placeId: placeId),
  );
}

class _MembersView extends StatelessWidget {
  const _MembersView({required this.placeId});
  final String placeId;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    final canSetCoord =
        auth is Authenticated && sl<Permissions>().canSetCoordinator(auth.user);

    return BlocConsumer<MembersBloc, MembersState>(
      listener: (context, s) async {
        if (s.error != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(s.error!),
              backgroundColor: context.colors.danger,
            ),
          );
          context.read<MembersBloc>().add(const MembersFeedbackCleared());
          return;
        }
        final prompt = s.removePrompt;
        if (prompt != null) {
          context.read<MembersBloc>().add(const MembersFeedbackCleared());
          final ok = await confirmDialog(
            context,
            title: 'Remove ${prompt.item.user.displayName}?',
            message: prompt.upcomingShifts > 0
                ? '${prompt.item.user.displayName} has ${prompt.upcomingShifts} upcoming shifts at this place. They stay assigned until you change them, and you will see who to call.'
                : '${prompt.item.user.displayName} will no longer be a member of this place.',
            confirmLabel: 'Remove',
            danger: true,
          );
          if (ok && context.mounted) {
            context.read<MembersBloc>().add(
              MemberRemovalConfirmed(
                item: prompt.item,
                upcomingShifts: prompt.upcomingShifts,
              ),
            );
          }
          return;
        }
        final affected = s.affectedRows;
        if (affected != null) {
          context.read<MembersBloc>().add(const MembersFeedbackCleared());
          context.push('/affected', extra: affected);
        }
      },
      builder: (context, s) {
        if (s.loading) {
          return const AppPage(title: 'Members', children: [SkeletonList()]);
        }
        final rotatingItems = [
          for (final item in s.data.items)
            if (item.membership.isGuard && item.membership.fixedSlotId == null)
              item,
        ];
        final rotatingIndex = {
          for (var i = 0; i < rotatingItems.length; i++)
            rotatingItems[i].membership.id: i,
        };
        var rotationNo = 0;
        return AppPage(
          title: 'Members',
          bottom: FilledButton.icon(
            icon: const Icon(Icons.person_add_outlined),
            label: const Text('Add member'),
            onPressed: () => context.push('/manage/place/$placeId/members/add'),
          ),
          children: [
            const OfflineBanner(),
            for (final item in s.data.items)
              () {
                final m = item.membership;
                final rotating = m.isGuard && m.fixedSlotId == null;
                final no = rotating ? ++rotationNo : null;
                final orderIndex = rotatingIndex[m.id];
                return AppCard(
                  child: Row(
                    children: [
                      GuardAvatar(name: item.user.displayName),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.user.displayName,
                              style: context.text.titleMedium?.copyWith(
                                color: item.user.isActive
                                    ? null
                                    : context.colors.muted,
                                decoration: item.user.isActive
                                    ? null
                                    : TextDecoration.lineThrough,
                              ),
                            ),
                            Text(
                              item.user.phone,
                              style: context.text.bodyMedium?.copyWith(
                                color: context.colors.muted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                if (!item.user.isActive)
                                  const StatusChip(
                                    'Unavailable',
                                    tone: Tone.neutral,
                                  ),
                                if (rotating) StatusChip('Rotation $no'),
                                if (m.isGuard && !rotating)
                                  StatusChip(
                                    item.fixedSlot == null
                                        ? 'Fixed'
                                        : 'Fixed ${slotLabel(item.fixedSlot!)}',
                                    tone: Tone.primary,
                                  ),
                                if (m.isCoordinator)
                                  const StatusChip(
                                    'Coordinator',
                                    tone: Tone.primary,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (orderIndex != null)
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Move ${item.user.displayName} up',
                              visualDensity: VisualDensity.compact,
                              onPressed: orderIndex == 0
                                  ? null
                                  : () => _move(context, m.id, -1),
                              icon: const Icon(Icons.keyboard_arrow_up),
                            ),
                            IconButton(
                              tooltip: 'Move ${item.user.displayName} down',
                              visualDensity: VisualDensity.compact,
                              onPressed: orderIndex == rotatingItems.length - 1
                                  ? null
                                  : () => _move(context, m.id, 1),
                              icon: const Icon(Icons.keyboard_arrow_down),
                            ),
                          ],
                        ),
                      PopupMenuButton<String>(
                        onSelected: (v) => _act(context, v, item, s.data),
                        itemBuilder: (_) => [
                          if (m.isGuard)
                            const PopupMenuItem(
                              value: 'fixed',
                              child: Text('Set fixed shift'),
                            ),
                          PopupMenuItem(
                            value: 'guard',
                            child: Text(
                              m.isGuard ? 'Not a guard here' : 'Make guard',
                            ),
                          ),
                          if (canSetCoord)
                            PopupMenuItem(
                              value: 'coordinator',
                              child: Text(
                                m.isCoordinator
                                    ? 'Remove coordinator'
                                    : 'Make coordinator',
                              ),
                            ),
                          const PopupMenuItem(
                            value: 'remove',
                            child: Text('Remove from place'),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }(),
          ],
        );
      },
    );
  }

  void _move(BuildContext context, String membershipId, int delta) {
    if (!ensureOnline(context)) return;
    context.read<MembersBloc>().add(
      MemberMoved(membershipId: membershipId, delta: delta),
    );
  }

  Future<void> _act(
    BuildContext context,
    String action,
    MemberItem item,
    MembersData data,
  ) async {
    if (!ensureOnline(context)) return;
    final bloc = context.read<MembersBloc>();
    final m = item.membership;
    switch (action) {
      case 'fixed':
        final choice = await showModalBottomSheet<String>(
          context: context,
          builder: (ctx) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                ListTile(
                  title: const Text('Rotating (moves one shift each night)'),
                  onTap: () => Navigator.pop(ctx, ''),
                ),
                for (final s in data.slots)
                  ListTile(
                    title: Text('Always ${slotLabel(s)}'),
                    onTap: () => Navigator.pop(ctx, s.id),
                  ),
              ],
            ),
          ),
        );
        if (choice == null || !context.mounted) return;
        bloc.add(MemberFixedSlotChanged(membership: m, slotId: choice));
      case 'guard':
        bloc.add(MemberGuardToggled(m));
      case 'coordinator':
        bloc.add(MemberCoordinatorToggled(m));
      case 'remove':
        bloc.add(MemberRemovalRequested(item));
    }
  }
}
