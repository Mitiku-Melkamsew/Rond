import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/dashed_card.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/guard_avatar.dart';
import '../../../members/domain/entities/app_user.dart';
import '../../domain/entities/place_duty.dart';

/// Compact place row inside a grouped list (kept for places_and_detail compatibility).
class PlaceDutyRow extends StatelessWidget {
  const PlaceDutyRow(
    this.duty, {
    super.key,
    this.canManage = false,
    this.hasNewUpdate = false,
  });
  final PlaceDuty duty;
  final bool canManage;
  final bool hasNewUpdate;

  @override
  Widget build(BuildContext context) =>
      PlaceDutyCard(duty, canManage: canManage, hasNewUpdate: hasNewUpdate);
}

/// Place duty card matching Places.png: status dot, on-duty guards with call chips,
/// optional coordinator contact strip, and clean expand/collapse when extra guards exist.
class PlaceDutyCard extends StatefulWidget {
  const PlaceDutyCard(
    this.duty, {
    super.key,
    this.canManage = false,
    this.hasNewUpdate = false,
  });
  final PlaceDuty duty;
  final bool canManage;
  final bool hasNewUpdate;

  @override
  State<PlaceDutyCard> createState() => _PlaceDutyCardState();
}

class _PlaceDutyCardState extends State<PlaceDutyCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final duty = widget.duty;
    final c = context.colors;
    final time = context.read<CommunityTime>();
    final covered = duty.onDuty.isNotEmpty;
    final dotColor = covered ? c.success : (duty.offDuty ? c.muted : c.danger);
    final statusText = covered
        ? 'On duty · ${time.range(duty.onDuty.first.shift.start, duty.onDuty.first.shift.end, showPeriod: false)}'
        : (duty.offDuty ? 'Off duty' : 'Nobody on duty');
    final canExpand = duty.coordinator != null || duty.onDuty.length > 2;

    final visibleGuards = (!canExpand || _expanded)
        ? duty.onDuty
        : duty.onDuty.take(2).toList();

    return AppCard(
      onTap: canExpand ? () => setState(() => _expanded = !_expanded) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              Gap.md,
              if (widget.hasNewUpdate) ...[
                Tooltip(
                  message: 'New place update',
                  child: Container(
                    key: const ValueKey('new-place-update'),
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: c.danger,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Gap.sm,
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      duty.place.displayName,
                      style: context.text.titleMedium,
                    ),
                    Text(
                      statusText,
                      style: context.text.bodyMedium?.copyWith(
                        color: !covered && !duty.offDuty ? c.danger : c.muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.canManage)
                IconButton(
                  tooltip: 'Manage place',
                  constraints: const BoxConstraints(
                    minWidth: AppSizes.pill,
                    minHeight: AppSizes.pill,
                  ),
                  onPressed: () =>
                      context.push('/manage/place/${duty.place.id}'),
                  icon: Icon(Icons.tune, color: c.muted),
                ),
              if (canExpand)
                IconButton(
                  tooltip: _expanded ? 'Collapse' : 'Expand',
                  constraints: const BoxConstraints(
                    minWidth: AppSizes.pill,
                    minHeight: AppSizes.pill,
                  ),
                  onPressed: () => setState(() => _expanded = !_expanded),
                  icon: Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: c.muted,
                  ),
                ),
            ],
          ),
          if (covered) ...[Gap.md, _TwoColGuardGrid(guards: visibleGuards)],
          if (_expanded && duty.coordinator != null) ...[
            Gap.md,
            _CoordinatorStrip(coordinator: duty.coordinator!),
          ],
        ],
      ),
    );
  }
}

class _TwoColGuardGrid extends StatelessWidget {
  const _TwoColGuardGrid({required this.guards});
  final List<DutyGuard> guards;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < guards.length; i += 2) {
      final first = guards[i];
      final second = i + 1 < guards.length ? guards[i + 1] : null;
      rows.add(
        Row(
          children: [
            Expanded(child: _PlaceGuardChip(user: first.user)),
            if (second != null) ...[
              Gap.sm,
              Expanded(child: _PlaceGuardChip(user: second.user)),
            ],
          ],
        ),
      );
      if (i + 2 < guards.length) rows.add(Gap.sm);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

class _PlaceGuardChip extends StatelessWidget {
  const _PlaceGuardChip({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(AppRadius.md);
    return Tooltip(
      message: 'Call ${user.displayName}',
      child: Material(
        color: c.surfaceSubtle,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: () => launchUrl(Uri(scheme: 'tel', path: user.phone)),
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSizes.callChip),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: c.outline),
            ),
            child: Row(
              children: [
                GuardAvatar(name: user.displayName, size: 32),
                Gap.sm,
                Expanded(
                  child: Text(
                    user.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleMedium?.copyWith(
                      fontSize: AppFont.body,
                    ),
                  ),
                ),
                Gap.xs,
                Icon(
                  Icons.phone_outlined,
                  size: AppSizes.icon,
                  color: context.scheme.onSurface,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CoordinatorStrip extends StatelessWidget {
  const _CoordinatorStrip({required this.coordinator});
  final AppUser coordinator;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      onTap: () => launchUrl(Uri(scheme: 'tel', path: coordinator.phone)),
      child: DashedCard(
        borderColor: c.outline,
        backgroundColor: c.surface,
        borderRadius: AppRadius.md,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            Icon(
              Icons.person_outline_rounded,
              size: AppSizes.icon,
              color: c.muted,
            ),
            Gap.md,
            Expanded(
              child: Text(
                'Call coordinator · ${coordinator.displayName.split(' ').first}',
                style: context.text.titleMedium?.copyWith(
                  fontSize: AppFont.body,
                ),
              ),
            ),
            Icon(Icons.phone_outlined, size: AppSizes.icon, color: c.primary),
          ],
        ),
      ),
    );
  }
}
