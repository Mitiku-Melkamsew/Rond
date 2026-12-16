import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/injection.dart';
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
import '../../../../core/widgets/status_chip.dart';
import '../../../places/presentation/widgets/slot_labels.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../../domain/entities/app_user.dart';
import '../blocs/members_bloc.dart';
import '../blocs/members_event.dart';
import '../blocs/members_state.dart';

/// MEM-1..3, AVL-3: one member's phone, availability, rotation order and roles.
class MemberDetailPage extends StatefulWidget {
  const MemberDetailPage({
    super.key,
    required this.userId,
    required this.canSetCoord,
  });

  final String userId;
  final bool canSetCoord;

  @override
  State<MemberDetailPage> createState() => _MemberDetailPageState();
}

class _MemberDetailPageState extends State<MemberDetailPage> {
  bool? _pendingUnavailable;
  DateTime? _pendingUntil;
  String? _pendingReason;

  @override
  Widget build(BuildContext context) {
    final now = nowUtc();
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
                                ? (_pendingUntil ?? AppUser.unavailableForever)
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
                const SizedBox(width: AppSpacing.md),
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
                              Navigator.pop(ctx, AppUser.unavailableForever),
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
                            AppUser.isUnavailableForever(effectiveUntil)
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
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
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
