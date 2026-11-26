import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/text/name_casing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/guard_tile.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../domain/entities/place_duty.dart';

class PlaceDutyCard extends StatelessWidget {
  const PlaceDutyCard(this.duty, {super.key});
  final PlaceDuty duty;

  @override
  Widget build(BuildContext context) {
    final time = context.read<CommunityTime>();
    final covered = duty.onDuty.isNotEmpty;
    return AppCard(
      onTap: () => context.go('/places/${duty.place.id}'),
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
          Gap.sm,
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
