import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/clock/clock.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/time/time_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_tile.dart';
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
    final now = sl.isRegistered<Clock>()
        ? sl<Clock>().now()
        : DateTime.now().toUtc();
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
                  const SizedBox(width: 8),
                  _FilterChipButton(
                    label: 'Unassigned\n$unassignedCount',
                    selected: _filter == _MembersFilter.unassigned,
                    onTap: () =>
                        setState(() => _filter = _MembersFilter.unassigned),
                  ),
                  const SizedBox(width: 8),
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

                final subtitle = unavailable && item.user.unavailableUntil != null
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
                    rotatingCount: rotatingItems.length,
                  ),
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
                        const SizedBox(width: 8),
                      ] else if (unassigned) ...[
                        const StatusChip('Unassigned', tone: Tone.warning),
                        const SizedBox(width: 8),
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
              foregroundColor: Colors.white,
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
    required int rotatingCount,
  }) async {
    final bloc = context.read<MembersBloc>();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: bloc,
          child: _MemberDetailPage(
            userId: item.user.id,
            canSetCoord: canSetCoord,
            rotatingCount: rotatingCount,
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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

class _MemberDetailPage extends StatefulWidget {
  const _MemberDetailPage({
    required this.userId,
    required this.canSetCoord,
    required this.rotatingCount,
  });

  final String userId;
  final bool canSetCoord;
  final int rotatingCount;

  @override
  State<_MemberDetailPage> createState() => _MemberDetailPageState();
}

class _MemberDetailPageState extends State<_MemberDetailPage> {
  bool? _pendingUnavailable;
  DateTime? _pendingUntil;
  String? _pendingReason;

  @override
  Widget build(BuildContext context) {
    final now = sl.isRegistered<Clock>()
        ? sl<Clock>().now()
        : DateTime.now().toUtc();
    final time = context.read<CommunityTime?>();

    return BlocBuilder<MembersBloc, MembersState>(
      builder: (context, s) {
        final item = s.data.items
            .where((i) => i.user.id == widget.userId)
            .firstOrNull;
        if (item == null) {
          return const AppPage(
            title: 'Member',
            children: [Text('Member not found')],
          );
        }

        final bloc = context.read<MembersBloc>();
        final m = item.membership;
        final rotatingItems = [
          for (final i in s.data.items)
            if (i.membership.isGuard && i.membership.fixedSlotId == null) i,
        ];
        final orderIndex = rotatingItems.indexWhere(
          (i) => i.membership.id == m.id,
        );
        final currentlyUnavailable = item.user.isUnavailableAt(now);
        final isUnavailable = _pendingUnavailable ?? currentlyUnavailable;
        final effectiveUntil = _pendingUntil ?? item.user.unavailableUntil;

        return AppPage(
          title: item.user.displayName,
          headingSubtitle: m.isCoordinator ? 'Coordinator' : 'Guard',
          bottom: OnlineBuilder(
            builder: (_, online) => FilledButton(
              onPressed: !online
                  ? null
                  : () {
                      if (_pendingUnavailable != null) {
                        bloc.add(
                          MemberAvailabilityChanged(
                            userId: item.user.id,
                            until: _pendingUnavailable!
                                ? (_pendingUntil ??
                                      DateTime.utc(2099, 1, 1))
                                : null,
                            reason: _pendingUnavailable!
                                ? _pendingReason
                                : null,
                          ),
                        );
                      }
                      Navigator.of(context).pop();
                    },
              child: const Text('Save'),
            ),
          ),
          children: [
            const OfflineBanner(),
            AppCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Phone', style: context.text.titleMedium),
                        Text(
                          item.user.phone,
                          style: context.text.bodyMedium?.copyWith(
                            color: context.colors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  CallButton(
                    name: item.user.displayName,
                    phone: item.user.phone,
                  ),
                ],
              ),
            ),
            Text(
              'Availability',
              style: context.text.labelLarge?.copyWith(
                color: context.colors.muted,
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: _AvailabilityChoice(
                    label: 'Available',
                    selected: !isUnavailable,
                    onTap: () => setState(() {
                      _pendingUnavailable = false;
                      _pendingUntil = null;
                      _pendingReason = null;
                    }),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _AvailabilityChoice(
                    label: 'Unavailable',
                    selected: isUnavailable,
                    onTap: () => setState(() {
                      _pendingUnavailable = true;
                      _pendingUntil ??= now.add(const Duration(days: 3));
                    }),
                  ),
                ),
              ],
            ),
            if (isUnavailable && effectiveUntil != null)
              AppCard(
                onTap: () async {
                  final picked = await showModalBottomSheet<DateTime>(
                    context: context,
                    builder: (ctx) => AppSheet(
                      title: 'Unavailable until',
                      children: [
                        AppTile(
                          title: 'Tomorrow',
                          onTap: () => Navigator.pop(
                            ctx,
                            now.add(const Duration(days: 1)),
                          ),
                        ),
                        AppTile(
                          title: 'In 3 days',
                          onTap: () => Navigator.pop(
                            ctx,
                            now.add(const Duration(days: 3)),
                          ),
                        ),
                        AppTile(
                          title: 'In 1 week',
                          onTap: () => Navigator.pop(
                            ctx,
                            now.add(const Duration(days: 7)),
                          ),
                        ),
                        AppTile(
                          title: 'Not sure',
                          onTap: () =>
                              Navigator.pop(ctx, DateTime.utc(2099, 1, 1)),
                        ),
                      ],
                    ),
                  );
                  if (picked != null && mounted) {
                    setState(() {
                      _pendingUnavailable = true;
                      _pendingUntil = picked;
                    });
                  }
                },
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            effectiveUntil.year >= 2090
                                ? 'Until further notice'
                                : 'Until ${time != null ? time.day(effectiveUntil) : TimeFormatter.day(effectiveUntil)}',
                            style: context.text.titleMedium,
                          ),
                          Text(
                            'Tap to change return date',
                            style: context.text.bodySmall?.copyWith(
                              color: context.colors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const StatusChip('Unavailable', tone: Tone.warning),
                  ],
                ),
              ),
            AppCard(
              onTap: orderIndex < 0
                  ? null
                  : () async {
                      if (!ensureOnline(context)) return;
                      await showModalBottomSheet<void>(
                        context: context,
                        builder: (ctx) => AppSheet(
                          title: 'Rotation order',
                          children: [
                            AppTile(
                              title: 'Move up',
                              leading: const Icon(Icons.arrow_upward),
                              onTap: orderIndex == 0
                                  ? null
                                  : () {
                                      Navigator.pop(ctx);
                                      bloc.add(
                                        MemberMoved(
                                          membershipId: m.id,
                                          delta: -1,
                                        ),
                                      );
                                    },
                            ),
                            AppTile(
                              title: 'Move down',
                              leading: const Icon(Icons.arrow_downward),
                              onTap: orderIndex >= rotatingItems.length - 1
                                  ? null
                                  : () {
                                      Navigator.pop(ctx);
                                      bloc.add(
                                        MemberMoved(
                                          membershipId: m.id,
                                          delta: 1,
                                        ),
                                      );
                                    },
                            ),
                          ],
                        ),
                      );
                    },
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Rotation order', style: context.text.titleMedium),
                        Text(
                          orderIndex >= 0
                              ? '${orderIndex + 1} of ${rotatingItems.length}'
                              : (m.isGuard ? 'Fixed shift' : 'Not a guard'),
                          style: context.text.bodySmall?.copyWith(
                            color: context.colors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (orderIndex >= 0)
                    Icon(Icons.chevron_right, color: context.colors.muted),
                ],
              ),
            ),
            if (m.isGuard)
              AppCard(
                onTap: () async {
                  if (!ensureOnline(context)) return;
                  final choice = await showModalBottomSheet<String>(
                    context: context,
                    builder: (ctx) => AppSheet(
                      title: 'Fixed slot',
                      children: [
                        AppTile(
                          title: 'None (rotates each night)',
                          onTap: () => Navigator.pop(ctx, ''),
                        ),
                        for (final slot in s.data.slots)
                          AppTile(
                            title: 'Always ${slotLabel(slot)}',
                            onTap: () => Navigator.pop(ctx, slot.id),
                          ),
                      ],
                    ),
                  );
                  if (choice != null && context.mounted) {
                    bloc.add(
                      MemberFixedSlotChanged(membership: m, slotId: choice),
                    );
                  }
                },
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Fixed slot', style: context.text.titleMedium),
                          Text(
                            item.fixedSlot != null
                                ? slotLabel(item.fixedSlot!)
                                : 'None',
                            style: context.text.bodySmall?.copyWith(
                              color: context.colors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: context.colors.muted),
                  ],
                ),
              ),
            if (widget.canSetCoord)
              AppCard(
                onTap: () {
                  if (!ensureOnline(context)) return;
                  bloc.add(MemberCoordinatorToggled(m));
                },
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Coordinator', style: context.text.titleMedium),
                          Text(
                            m.isCoordinator ? 'Yes' : 'No',
                            style: context.text.bodySmall?.copyWith(
                              color: context.colors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: m.isCoordinator,
                      onChanged: (_) {
                        if (!ensureOnline(context)) return;
                        bloc.add(MemberCoordinatorToggled(m));
                      },
                    ),
                  ],
                ),
              ),
            Gap.sm,
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: context.colors.danger,
              ),
              onPressed: () {
                if (!ensureOnline(context)) return;
                Navigator.of(context).pop();
                bloc.add(MemberRemovalRequested(item));
              },
              child: const Text('Remove from place'),
            ),
          ],
        );
      },
    );
  }
}

class _AvailabilityChoice extends StatelessWidget {
  const _AvailabilityChoice({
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
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? context.scheme.primary : c.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: selected ? context.scheme.primary : c.outline,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: context.text.titleSmall?.copyWith(
            color: selected ? context.scheme.onPrimary : null,
          ),
        ),
      ),
    );
  }
}
