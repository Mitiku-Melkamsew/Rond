import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/text/name_casing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_tile.dart';
import '../../../../core/widgets/call_button.dart';
import '../../../../core/widgets/guard_avatar.dart';
import '../../../../core/widgets/guard_tile.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../domain/entities/place_duty.dart';

/// Compact place row inside a grouped list on the Tonight home screen.
/// Managers get a one-tap route into the place's management hub.
class PlaceDutyRow extends StatelessWidget {
  const PlaceDutyRow(this.duty, {super.key, this.canManage = false});
  final PlaceDuty duty;
  final bool canManage;

  Widget _manageButton(BuildContext context) => IconButton(
    tooltip: 'Manage place',
    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
    onPressed: () => context.push('/manage/place/${duty.place.id}'),
    icon: Icon(Icons.tune, color: context.colors.muted),
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (duty.onDuty.isNotEmpty) {
      final first = duty.onDuty.first;
      final extra = duty.onDuty.length - 1;
      final title = extra > 0
          ? '${first.user.displayName} +$extra'
          : first.user.displayName;
      return AppTile(
        onTap: () => context.push('/places/${duty.place.id}'),
        leading: GuardAvatar(name: first.user.displayName),
        title: title,
        subtitle: '${duty.place.displayName} · on duty now',
        dormant: !first.user.isActive,
        trailing: canManage
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CallButton(
                    name: first.user.displayName,
                    phone: first.user.phone,
                  ),
                  _manageButton(context),
                ],
              )
            : CallButton(name: first.user.displayName, phone: first.user.phone),
      );
    }

    final dotColor = duty.offDuty ? c.muted : c.danger;
    return AppTile(
      onTap: () => context.push('/places/${duty.place.id}'),
      leading: SizedBox(
        width: AppSizes.avatar,
        child: Center(
          child: Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
        ),
      ),
      title: duty.place.displayName,
      subtitle: duty.offDuty ? 'Off duty' : 'Nobody on duty',
      trailing: canManage
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _manageButton(context),
                Icon(Icons.chevron_right, color: context.colors.muted),
              ],
            )
          : null,
      showChevron: !canManage,
    );
  }
}

class PlaceDutyCard extends StatelessWidget {
  const PlaceDutyCard(this.duty, {super.key});
  final PlaceDuty duty;

  @override
  Widget build(BuildContext context) {
    final time = context.read<CommunityTime>();
    final covered = duty.onDuty.isNotEmpty;
    return AppCard(
      onTap: () => context.push('/places/${duty.place.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  duty.place.displayName,
                  style: context.text.titleLarge,
                ),
              ),
              StatusChip(
                covered
                    ? 'On duty'
                    : (duty.offDuty ? 'Off duty' : AppStrings.noGuardOnDuty),
                tone: covered
                    ? Tone.success
                    : (duty.offDuty ? Tone.neutral : Tone.danger),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (covered)
            for (final g in duty.onDuty)
              GuardTile(
                name: g.user.displayName,
                phone: g.user.phone,
                subtitle: time.range(g.shift.start, g.shift.end),
                badge: g.fromPlace == null
                    ? null
                    : 'from ${NameCasing.titleCase(g.fromPlace!)}',
                dormant: !g.user.isActive,
              )
          else if (duty.nextShift != null)
            Text(
              'Next: ${time.range(duty.nextShift!.start, duty.nextShift!.end)}',
              style: context.text.bodyMedium?.copyWith(
                color: context.colors.muted,
              ),
            ),
        ],
      ),
    );
  }
}
