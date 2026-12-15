import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/time/time_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/guard_avatar.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../places/domain/entities/slot.dart';
import '../blocs/rotation_setup_state.dart';
import 'assign_filter_pill.dart';

Future<String?> showAssignGuardSheet(
  BuildContext context, {
  required int slotIndex,
  required Slot slot,
  required RotationSetupState state,
  required DateTime now,
  required CommunityTime? time,
}) {
  var query = '';
  var filter = AssignFilter.unassigned;

  return showModalBottomSheet<String?>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        final unassigned = [
          for (final guard in state.activeGuards)
            if (!state.slotByUser.containsKey(guard.user.id) &&
                !guard.user.isUnavailableAt(now))
              guard,
        ];
        final otherShifts = [
          for (final guard in state.activeGuards)
            if (state.slotByUser[guard.user.id] != null &&
                state.slotByUser[guard.user.id] != slot.id &&
                !guard.user.isUnavailableAt(now))
              guard,
        ];
        final unavailable = [
          for (final guard in state.activeGuards)
            if (guard.user.isUnavailableAt(now)) guard,
        ];
        final candidates = switch (filter) {
          AssignFilter.unassigned => unassigned,
          AssignFilter.otherShifts => otherShifts,
          AssignFilter.unavailable => unavailable,
        };
        final filtered = [
          for (final guard in candidates)
            if (query.isEmpty ||
                guard.user.displayName.toLowerCase().contains(query) ||
                guard.user.phone.contains(query))
              guard,
        ];
        final slotIndexById = {
          for (var i = 0; i < state.slots.length; i++) state.slots[i].id: i,
        };

        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.78,
          ),
          child: AppSheet(
            title: 'Assign to Shift ${slotIndex + 1}',
            children: [
              AppTextField(
                label: 'Search by name',
                asSearch: true,
                onChanged: (value) =>
                    setSheetState(() => query = value.toLowerCase().trim()),
              ),
              Gap.sm,
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterPill(
                      label: 'Unassigned\n${unassigned.length}',
                      selected: filter == AssignFilter.unassigned,
                      onTap: () =>
                          setSheetState(() => filter = AssignFilter.unassigned),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    FilterPill(
                      label: 'Other shifts\n${otherShifts.length}',
                      selected: filter == AssignFilter.otherShifts,
                      onTap: () => setSheetState(
                        () => filter = AssignFilter.otherShifts,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    FilterPill(
                      label: 'Unavailable\n${unavailable.length}',
                      selected: filter == AssignFilter.unavailable,
                      onTap: () => setSheetState(
                        () => filter = AssignFilter.unavailable,
                      ),
                    ),
                  ],
                ),
              ),
              Gap.sm,
              Flexible(
                child: filtered.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(AppSpacing.lg),
                        child: Text('No guards match this filter.'),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final guard = filtered[i];
                          final otherId = state.slotByUser[guard.user.id];
                          final otherIndex = otherId == null
                              ? null
                              : slotIndexById[otherId];
                          final subtitle = filter == AssignFilter.unavailable
                              ? (guard.user.unavailableUntil != null
                                    ? 'Back ${time != null ? time.day(guard.user.unavailableUntil!) : TimeFormatter.day(guard.user.unavailableUntil!)}'
                                    : 'Unavailable')
                              : otherIndex != null
                              ? 'On Shift ${otherIndex + 1}'
                              : 'Unassigned';
                          final chipText = switch (filter) {
                            AssignFilter.unassigned => 'Unassigned',
                            AssignFilter.otherShifts => 'Move here',
                            AssignFilter.unavailable => 'Unavailable',
                          };
                          final chipTone = switch (filter) {
                            AssignFilter.unassigned => Tone.warning,
                            AssignFilter.otherShifts => Tone.success,
                            AssignFilter.unavailable => Tone.warning,
                          };

                          return Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.sm,
                            ),
                            child: AppCard(
                              onTap: () => Navigator.pop(ctx, guard.user.id),
                              child: Row(
                                children: [
                                  GuardAvatar(name: guard.user.displayName),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          guard.user.displayName,
                                          style: ctx.text.titleMedium,
                                        ),
                                        Text(
                                          subtitle,
                                          style: ctx.text.bodySmall?.copyWith(
                                            color: ctx.colors.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  StatusChip(chipText, tone: chipTone),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              Gap.xs,
              Text(
                switch (filter) {
                  AssignFilter.unassigned =>
                    'Tap a guard to assign. This closes.',
                  AssignFilter.otherShifts =>
                    'Moves the guard to Shift ${slotIndex + 1}.',
                  AssignFilter.unavailable => 'You can still assign them.',
                },
                textAlign: TextAlign.center,
                style: ctx.text.bodySmall?.copyWith(color: ctx.colors.muted),
              ),
            ],
          ),
        );
      },
    ),
  );
}
