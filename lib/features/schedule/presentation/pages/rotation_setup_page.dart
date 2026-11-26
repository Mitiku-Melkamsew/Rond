import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../places/domain/entities/slot.dart';
import '../../../places/presentation/widgets/slot_labels.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../../domain/entities/rotation_lineup_planner.dart';
import '../blocs/rotation_setup_bloc.dart';
import '../blocs/rotation_setup_event.dart';
import '../blocs/rotation_setup_state.dart';
import '../widgets/slot_dialog.dart';

/// SHF/ROT: 1) Watch slots (start-end times), 2) Today's shifts (guards per slot),
/// and generating coming nights by rotating co-assigned guards forward together.
class RotationSetupPage extends StatelessWidget {
  const RotationSetupPage({super.key, required this.placeId});
  final String placeId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<RotationSetupBloc>()..add(RotationSetupStarted(placeId)),
    child: _RotationSetupView(placeId: placeId),
  );
}

class _RotationSetupView extends StatelessWidget {
  const _RotationSetupView({required this.placeId});
  final String placeId;

  Future<void> _editSlot(BuildContext context, [Slot? existing]) async {
    if (!ensureOnline(context)) return;
    final r = await showDialog<SlotInput>(
      context: context,
      builder: (_) => SlotDialog(existing: existing),
    );
    if (r == null || !context.mounted) return;
    context.read<RotationSetupBloc>().add(
      RotationSetupSlotSaved(
        existing: existing,
        startTime: r.start,
        startDayOffset: r.offset,
        durationMinutes: r.minutes,
      ),
    );
  }

  Future<void> _deleteSlot(BuildContext context, Slot s) async {
    if (!ensureOnline(context)) return;
    final ok = await confirmDialog(
      context,
      title: 'Delete this slot?',
      message:
          'Guards fixed to it become rotating. Existing shifts stay as they are.',
      confirmLabel: 'Delete',
      danger: true,
    );
    if (ok && context.mounted) {
      context.read<RotationSetupBloc>().add(RotationSetupSlotDeleted(s.id));
    }
  }

  Future<void> _pickGuardForSlot(
    BuildContext context,
    Slot slot,
    RotationSetupState s,
  ) async {
    final guards = s.activeGuards;
    if (guards.isEmpty) return;
    final chosen = await showModalBottomSheet<(String, bool)?>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Add guard to ${slotLabel(slot)}',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
            ),
            for (final item in guards)
              ListTile(
                title: Text(item.user.displayName),
                subtitle: Text(
                  s.slotByUser[item.user.id] == slot.id
                      ? (s.fixedUsers.contains(item.user.id)
                            ? 'Fixed in this slot'
                            : 'Watching this slot today (rotates)')
                      : 'Tap to put on this shift today',
                ),
                trailing: TextButton(
                  onPressed: () => Navigator.pop(ctx, (item.user.id, true)),
                  child: const Text('Fix here'),
                ),
                onTap: () => Navigator.pop(ctx, (item.user.id, false)),
              ),
          ],
        ),
      ),
    );
    if (chosen == null || !context.mounted) return;
    final (userId, isFixed) = chosen;
    context.read<RotationSetupBloc>().add(
      RotationSetupGuardAssigned(
        userId: userId,
        slotId: slot.id,
        isFixed: isFixed,
      ),
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<RotationSetupBloc, RotationSetupState>(
    listener: (context, s) {
      if (s.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.error!),
            backgroundColor: context.colors.danger,
          ),
        );
        context.read<RotationSetupBloc>().add(
          const RotationSetupNavigationCleared(),
        );
        return;
      }
      final lineup = s.previewLineup;
      if (lineup != null) {
        context.read<RotationSetupBloc>().add(
          const RotationSetupNavigationCleared(),
        );
        context.push('/manage/place/$placeId/rotation/preview', extra: lineup);
      }
    },
    builder: (context, s) {
      if (s.loading) {
        return const AppPage(
          title: 'Rotation setup',
          children: [SkeletonList()],
        );
      }
      final place = s.place;
      if (place == null) {
        return const AppPage(
          title: 'Rotation setup',
          children: [Text('Place not found')],
        );
      }
      final slots = s.slots;
      final activeGuards = s.activeGuards;
      final guardById = {for (final g in activeGuards) g.user.id: g.user};
      final bloc = context.read<RotationSetupBloc>();

      return AppPage(
        title: '${place.displayName} rotation',
        bottom: OnlineBuilder(
          builder: (_, online) => FilledButton(
            onPressed:
                slots.isEmpty ||
                    activeGuards.isEmpty ||
                    !s.lineupComplete ||
                    !online ||
                    s.saving
                ? null
                : () => bloc.add(const RotationSetupGenerateRequested()),
            child: const Text('Preview & generate'),
          ),
        ),
        children: [
          const OfflineBanner(),
          if (!s.isChronological)
            InfoBanner(
              'Slots are not in chronological night order, so rotation may jump times.',
              trailing: TextButton(
                onPressed: () {
                  if (!ensureOnline(context)) return;
                  bloc.add(
                    RotationSetupSlotsReordered([
                      for (final x in s.chronologicalSlots) x.id,
                    ]),
                  );
                },
                child: const Text('Sort by time'),
              ),
            ),
          const SectionLabel('1. Watch slots'),
          for (var i = 0; i < slots.length; i++)
            () {
              final slot = slots[i];
              return AppCard(
                onTap: () => _editSlot(context, slot),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            slotLabel(slot),
                            style: context.text.titleMedium,
                          ),
                          Text(
                            slot.startDayOffset == 1
                                ? 'After midnight (next morning)'
                                : 'Same evening',
                            style: context.text.bodySmall?.copyWith(
                              color: context.colors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (slots.length > 1)
                      IconButton(
                        tooltip: 'Move up',
                        onPressed: i == 0
                            ? null
                            : () {
                                if (!ensureOnline(context)) return;
                                final ids = [for (final x in slots) x.id];
                                final tmp = ids[i - 1];
                                ids[i - 1] = ids[i];
                                ids[i] = tmp;
                                bloc.add(RotationSetupSlotsReordered(ids));
                              },
                        icon: const Icon(Icons.arrow_upward, size: 18),
                      ),
                    if (slots.length > 1)
                      IconButton(
                        tooltip: 'Move down',
                        onPressed: i == slots.length - 1
                            ? null
                            : () {
                                if (!ensureOnline(context)) return;
                                final ids = [for (final x in slots) x.id];
                                final tmp = ids[i + 1];
                                ids[i + 1] = ids[i];
                                ids[i] = tmp;
                                bloc.add(RotationSetupSlotsReordered(ids));
                              },
                        icon: const Icon(Icons.arrow_downward, size: 18),
                      ),
                    IconButton(
                      tooltip: 'Delete slot',
                      color: context.colors.danger,
                      onPressed: () => _deleteSlot(context, slot),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              );
            }(),
          OutlinedButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Add slot'),
            onPressed: () => _editSlot(context),
          ),
          const SectionLabel("2. Today's shifts"),
          if (activeGuards.isEmpty)
            InfoBanner(
              "Add active guards in Members before assigning today's shifts.",
              tone: Tone.accent,
              trailing: TextButton(
                onPressed: () => context.push('/manage/place/$placeId/members'),
                child: const Text('Members'),
              ),
            )
          else ...[
            Text(
              'Pick the guard(s) working each slot today. Guards on the same shift today move together to the next slot tomorrow.',
              style: context.text.bodySmall?.copyWith(
                color: context.colors.muted,
              ),
            ),
            if (!s.lineupComplete)
              InfoBanner(
                activeGuards.length >= slots.length
                    ? "Assign at least 1 guard to every slot for today's shift before generating."
                    : "Assign all ${activeGuards.length} guards to today's shifts before generating.",
                tone: Tone.warning,
              ),
            for (final slot in slots)
              () {
                final assigned = [
                  for (final e in s.slotByUser.entries)
                    if (e.value == slot.id && guardById[e.key] != null)
                      guardById[e.key]!,
                ];
                return AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              slotLabel(slot),
                              style: context.text.titleMedium,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () =>
                                _pickGuardForSlot(context, slot, s),
                            icon: const Icon(Icons.person_add_alt_1, size: 18),
                            label: const Text('Assign'),
                          ),
                        ],
                      ),
                      if (assigned.isEmpty)
                        Text(
                          'No guard assigned for today',
                          style: context.text.bodySmall?.copyWith(
                            color: context.colors.warning,
                          ),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (final u in assigned)
                              InputChip(
                                label: Text(
                                  '${u.displayName} · ${s.fixedUsers.contains(u.id) ? 'Fixed' : 'Rotates'}',
                                ),
                                onPressed: () => bloc.add(
                                  RotationSetupGuardFixedToggled(u.id),
                                ),
                                onDeleted: () => bloc.add(
                                  RotationSetupGuardUnassigned(u.id),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                );
              }(),
            if (s.unassignedGuards.isNotEmpty)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Not on a shift today',
                      style: context.text.titleSmall,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final g in s.unassignedGuards)
                          StatusChip(g.user.displayName, tone: Tone.neutral),
                      ],
                    ),
                  ],
                ),
              ),
          ],
          const SectionLabel('How rotation works'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Each shift team moves one slot forward every night and wraps back to the first slot. Fixed guards stay in their chosen slot.',
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.muted,
                  ),
                ),
                if (slots.isNotEmpty && s.slotByUser.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  for (var n = 0; n < 3; n++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        '${n == 0 ? 'Today' : (n == 1 ? 'Tomorrow' : 'Day 3')}: ${[for (var j = 0; j < slots.length; j++) () {
                            final names = RotationLineupPlanner.previewNamesForSlot(slots: slots, activeGuards: activeGuards, slotByUser: s.slotByUser, fixedUsers: s.fixedUsers, nightOffset: n, slotIdx: j);
                            return '${slotLabel(slots[j])} (${names.isEmpty ? 'Open' : names.join(', ')})';
                          }()].join(' · ')}',
                        style: context.text.bodySmall,
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      );
    },
  );
}
