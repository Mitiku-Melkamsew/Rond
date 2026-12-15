import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/time/time_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/call_button.dart';
import '../../../../core/widgets/gap.dart';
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
import 'member_detail_page.dart';

/// MEM-1..3, AVL-3: place members, filter pills, and member detail page.
class MembersPage extends StatelessWidget {
  const MembersPage({super.key, required this.placeId});
  final String placeId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<MembersBloc>()..add(MembersStarted(placeId)),
    child: _MembersView(placeId: placeId),
  );
}

enum _MembersFilter { all, unassigned, unavailable }

class _MembersView extends StatefulWidget {
  const _MembersView({required this.placeId});
  final String placeId;

  @override
  State<_MembersView> createState() => _MembersViewState();
}

class _MembersViewState extends State<_MembersView> {
  _MembersFilter _filter = _MembersFilter.all;

  String get placeId => widget.placeId;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    final canSetCoord =
        auth is Authenticated && sl<Permissions>().canSetCoordinator(auth.user);
    final now = nowUtc();
    final time = context.read<CommunityTime?>();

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
          final ok = await _showRemoveSheet(context, prompt);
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

        final allItems = s.data.items;
        final rotatingItems = [
          for (final item in allItems)
            if (item.membership.isGuard && item.membership.fixedSlotId == null)
              item,
        ];
        final rotatingIndex = {
          for (var i = 0; i < rotatingItems.length; i++)
            rotatingItems[i].membership.id: i,
        };

        bool isUnassigned(MemberItem item) =>
            !item.membership.isGuard ||
            (item.membership.rotationOrder == null &&
                item.membership.fixedSlotId == null);

        bool isUnavailable(MemberItem item) =>
            !item.user.isActive || item.user.isUnavailableAt(now);

        final unassignedCount = allItems.where(isUnassigned).length;
        final unavailableCount = allItems.where(isUnavailable).length;

        final filtered = [
          for (final item in allItems)
            if (_filter == _MembersFilter.all ||
                (_filter == _MembersFilter.unassigned && isUnassigned(item)) ||
                (_filter == _MembersFilter.unavailable && isUnavailable(item)))
              item,
        ];

        final totalCount = allItems.length;
        return AppPage(
          title: 'Members',
          headingSubtitle:
              '$totalCount ${totalCount == 1 ? 'guard' : 'guards'}',
          bottom: FilledButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Add member'),
            onPressed: () => context.push('/manage/place/$placeId/members/add'),
          ),
          children: [
            const OfflineBanner(),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChipButton(
                    label: 'All $totalCount',
                    selected: _filter == _MembersFilter.all,
                    onTap: () => setState(() => _filter = _MembersFilter.all),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _FilterChipButton(
                    label: 'Unassigned\n$unassignedCount',
                    selected: _filter == _MembersFilter.unassigned,
                    onTap: () =>
                        setState(() => _filter = _MembersFilter.unassigned),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _FilterChipButton(
                    label: 'Unavailable\n$unavailableCount',
                    selected: _filter == _MembersFilter.unavailable,
                    onTap: () =>
                        setState(() => _filter = _MembersFilter.unavailable),
                  ),
                ],
              ),
            ),
            for (final item in filtered)
              () {
                final m = item.membership;
                final rotating = m.isGuard && m.fixedSlotId == null;
                final orderIndex = rotatingIndex[m.id];
                final unavailable = isUnavailable(item);
                final unassigned = isUnassigned(item);

                final subtitle =
                    unavailable && item.user.unavailableUntil != null
                    ? 'Unavailable until ${time != null ? time.day(item.user.unavailableUntil!) : TimeFormatter.day(item.user.unavailableUntil!)}'
                    : !item.user.isActive
                    ? 'Inactive'
                    : [
                        if (m.isCoordinator) 'Coordinator',
                        if (rotating && orderIndex != null)
                          'Rotation ${orderIndex + 1}',
                        if (m.isGuard && !rotating)
                          item.fixedSlot == null
                              ? 'Fixed'
                              : 'Fixed ${slotLabel(item.fixedSlot!)}',
                        if (!m.isGuard && !m.isCoordinator) 'Unassigned',
                      ].join(' · ');

                return AppCard(
                  onTap: () => _openDetail(
                    context,
                    item: item,
                    canSetCoord: canSetCoord,
                  ),
                  child: Row(
                    children: [
                      GuardAvatar(name: item.user.displayName),
                      const SizedBox(width: AppSpacing.md),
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
                              subtitle.isEmpty ? item.user.phone : subtitle,
                              style: context.text.bodySmall?.copyWith(
                                color: context.colors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (unavailable) ...[
                        const StatusChip('Unavailable', tone: Tone.warning),
                        const SizedBox(width: AppSpacing.sm),
                      ] else if (unassigned) ...[
                        const StatusChip('Unassigned', tone: Tone.warning),
                        const SizedBox(width: AppSpacing.sm),
                      ],
                      CallButton(
                        name: item.user.displayName,
                        phone: item.user.phone,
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

  Future<bool> _showRemoveSheet(
    BuildContext context,
    MemberRemovePrompt prompt,
  ) async {
    final name = prompt.item.user.displayName;
    final shifts = prompt.upcomingShifts;
    final subtitle = shifts > 0
        ? '$name has $shifts upcoming ${shifts == 1 ? 'shift' : 'shifts'}. They become empty and show up as gaps.'
        : '$name will no longer be a member of this place.';
    final ok = await showModalBottomSheet<bool>(
      context: context,
      builder: (ctx) => AppSheet(
        title: 'Remove $name?',
        subtitle: subtitle,
        children: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: ctx.colors.danger,
              foregroundColor: ctx.scheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove from place'),
          ),
          Gap.xs,
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep member'),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _openDetail(
    BuildContext context, {
    required MemberItem item,
    required bool canSetCoord,
  }) async {
    final bloc = context.read<MembersBloc>();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: bloc,
          child: MemberDetailPage(
            userId: item.user.id,
            canSetCoord: canSetCoord,
          ),
        ),
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: selected ? context.scheme.primary : c.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: selected ? context.scheme.primary : c.outline,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: context.text.bodySmall?.copyWith(
            color: selected ? context.scheme.onPrimary : null,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
