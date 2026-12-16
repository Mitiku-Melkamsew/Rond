import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/guard_avatar.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../../core/widgets/time_pickers.dart';
import '../../../places/domain/entities/slot.dart';
import '../../../places/presentation/widgets/slot_labels.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../../domain/entities/night_rotation_planner.dart';
import '../blocs/rotation_setup_bloc.dart';
import '../blocs/rotation_setup_event.dart';
import '../blocs/rotation_setup_state.dart';
import '../widgets/assign_guard_sheet.dart';
import '../widgets/night_timeline_widgets.dart';
import '../widgets/shift_timeline.dart';

/// SHF/ROT: 2-step rotation setup:
/// 1) Default nightly shifts on a draggable vertical timeline,
/// 2) Day 1 guards with fixed/rotating choice, then Preview.
class RotationSetupPage extends StatelessWidget {
  const RotationSetupPage({super.key, required this.placeId});
  final String placeId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<RotationSetupBloc>()..add(RotationSetupStarted(placeId)),
    child: _RotationSetupView(placeId: placeId),
  );
}

class _RotationSetupView extends StatefulWidget {
  const _RotationSetupView({required this.placeId});
  final String placeId;

  @override
  State<_RotationSetupView> createState() => _RotationSetupViewState();
}

class _RotationSetupViewState extends State<_RotationSetupView> {
  int _step = 0;
  List<NightShiftDraft>? _drafts;

  NightRotationPlanner get _planner => sl.isRegistered<NightRotationPlanner>()
      ? sl<NightRotationPlanner>()
      : NightRotationPlanner(
          context.read<CommunityTime?>() ??
              TimezoneCommunityTime('Africa/Addis_Ababa'),
        );

  String get placeId => widget.placeId;

  void _ensureDrafts(List<Slot> slots) {
    if (_drafts != null) return;
    if (slots.isEmpty) {
      _drafts = const [
        NightShiftDraft(
          startTime: Duration(hours: 18),
          startDayOffset: 0,
          durationMinutes: 720,
          guardIds: [],
        ),
      ];
    } else {
      _drafts = [
        for (final s in slots)
          NightShiftDraft(
            startTime: s.startTime,
            startDayOffset: s.startDayOffset,
            durationMinutes: s.durationMinutes,
            guardIds: const [],
          ),
      ];
    }
  }

  void _addShift() {
    final cur = _drafts;
    if (cur == null || cur.isEmpty) return;
    setState(() => _drafts = _planner.appendShift(cur));
  }

  void _removeShift(int index) {
    final cur = _drafts;
    if (cur == null || cur.length <= 1) return;
    setState(() => _drafts = _planner.removeShift(cur, index));
  }

  void _dragBoundary(int boundary, int deltaMinutes) {
    final cur = _drafts;
    if (cur == null || cur.isEmpty) return;
    final target =
        (boundary >= cur.length
            ? draftsEndMinutes(cur)
            : draftStartMinutes(cur[boundary])) +
        deltaMinutes;
    setState(() {
      _drafts = _planner.moveBoundary(
        current: cur,
        boundary: boundary,
        newMinutes: target,
      );
    });
  }

  Future<void> _pickBoundary(int boundary) async {
    final cur = _drafts;
    if (cur == null || cur.isEmpty) return;
    final minutes = boundary >= cur.length
        ? draftsEndMinutes(cur)
        : draftStartMinutes(cur[boundary]);
    final initial = TimeOfDay(hour: (minutes ~/ 60) % 24, minute: minutes % 60);
    final picked = await showAppTimePicker(context, initialTime: initial);
    if (picked == null || !mounted) return;
    final pickedMinutes = picked.hour * 60 + picked.minute;
    final normalized = picked.hour < 12 ? pickedMinutes + 1440 : pickedMinutes;
    setState(() {
      _drafts = _planner.moveBoundary(
        current: cur,
        boundary: boundary,
        newMinutes: normalized,
      );
    });
  }

  String? _disabledReason(RotationSetupState s, bool online) {
    if (!online) return 'Connect to preview and create nights';
    if (s.slots.isEmpty) return 'Add at least one shift to continue';
    if (s.activeGuards.isEmpty) {
      return 'Add at least one guard in Members to continue';
    }
    if (!s.lineupComplete) return 'Assign every shift to continue';
    return null;
  }

  Future<void> _pickGuardForSlot(
    BuildContext context,
    int slotIndex,
    Slot slot,
    RotationSetupState s,
  ) async {
    final bloc = context.read<RotationSetupBloc>();
    final chosen = await showAssignGuardSheet(
      context,
      slotIndex: slotIndex,
      slot: slot,
      state: s,
      now: nowUtc(),
      time: context.read<CommunityTime?>(),
    );
    if (chosen != null && context.mounted) {
      bloc.add(
        RotationSetupGuardAssigned(
          userId: chosen,
          slotId: slot.id,
          isFixed: s.fixedUsers.contains(chosen),
        ),
      );
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<RotationSetupBloc, RotationSetupState>(
    listenWhen: (a, b) =>
        (a.previewLineup == null && b.previewLineup != null) ||
        (!a.slotsApplied && b.slotsApplied) ||
        (a.error != b.error && b.error != null),
    listener: (context, s) {
      if (s.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.error!),
            backgroundColor: context.colors.danger,
          ),
        );
      }
      if (s.slotsApplied) {
        context.read<RotationSetupBloc>().add(
          const RotationSetupNavigationCleared(),
        );
        setState(() => _step = 1);
      }
      if (s.previewLineup != null) {
        final lineup = s.previewLineup!;
        context.read<RotationSetupBloc>().add(
          const RotationSetupNavigationCleared(),
        );
        context.push('/manage/place/$placeId/rotation/preview', extra: lineup);
      }
    },
    builder: (context, s) {
      if (s.loading) {
        return const AppPage(title: 'Rotation', children: [SkeletonList()]);
      }
      final bloc = context.read<RotationSetupBloc>();
      final slots = s.slots;
      final activeGuards = s.activeGuards;
      final guardById = {for (final g in activeGuards) g.user.id: g.user};

      if (_step == 0) {
        _ensureDrafts(slots);
        final drafts = _drafts!;
        final canAddShift =
            drafts.isNotEmpty && drafts.last.durationMinutes >= 60;

        return AppPage(
          title: 'Rotation',
          headingSubtitle: 'Step 1 of 2 · Default nightly shifts',
          bottom: OnlineBuilder(
            builder: (_, online) => Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: !canAddShift || s.saving ? null : _addShift,
                    icon: const Icon(Icons.add),
                    label: const Text('Add shift'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton(
                    onPressed: !online || s.saving
                        ? null
                        : () {
                            ScaffoldMessenger.of(context).clearSnackBars();
                            bloc.add(RotationSetupSlotsApplied(drafts));
                          },
                    child: s.saving
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save defaults & continue'),
                  ),
                ),
              ],
            ),
          ),
          children: [
            const OfflineBanner(),
            ShiftTimeline(
              drafts: drafts,
              onNudge: _dragBoundary,
              onPickBoundary: _pickBoundary,
              cardBuilder: (context, i, minHeight) => ShiftTimelineCard(
                minHeight: minHeight,
                title: 'Shift ${i + 1}',
                subtitle: shiftRangeLabel(drafts[i]),
                onDelete: drafts.length > 1 ? () => _removeShift(i) : null,
              ),
            ),
            Text(
              'These are recurring defaults. Add shift splits only the '
              'last shift; drag boundaries to adjust. Individual nights '
              'can be edited separately.',
              textAlign: TextAlign.center,
              style: context.text.bodySmall?.copyWith(
                color: context.colors.muted,
              ),
            ),
          ],
        );
      }

      return AppPage(
        title: 'Rotation',
        headingSubtitle: 'Step 2 of 2 · Day 1 guards',
        bottom: OnlineBuilder(
          builder: (_, online) {
            final disabledReason = _disabledReason(s, online);
            return Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: s.saving
                        ? null
                        : () => setState(() => _step = 0),
                    child: const Text('Back'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton(
                    onPressed: disabledReason != null || s.saving
                        ? null
                        : () =>
                              bloc.add(const RotationSetupGenerateRequested()),
                    child: const Text('Preview'),
                  ),
                ),
              ],
            );
          },
        ),
        children: [
          const OfflineBanner(),
          Text(
            'Assign guards for the first night. The rotation continues from here.',
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.muted,
            ),
          ),
          if (activeGuards.isEmpty)
            InfoBanner(
              'Add active guards in Members before assigning shifts.',
              tone: Tone.primary,
              trailing: TextButton(
                onPressed: () => context.push('/manage/place/$placeId/members'),
                child: const Text('Members'),
              ),
            )
          else ...[
            for (var i = 0; i < slots.length; i++)
              () {
                final slot = slots[i];
                final assigned = [
                  for (final e in s.slotByUser.entries)
                    if (e.value == slot.id && guardById[e.key] != null)
                      guardById[e.key]!,
                ];
                final allFixed =
                    assigned.isNotEmpty &&
                    assigned.every((u) => s.fixedUsers.contains(u.id));
                return AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Shift ${i + 1} · ${slotLabel(slot)}',
                        style: context.text.titleMedium,
                      ),
                      Gap.sm,
                      for (final u in assigned)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: Row(
                            children: [
                              GuardAvatar(name: u.displayName, size: 28),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Text(
                                  u.displayName,
                                  style: context.text.bodyLarge,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Remove ${u.displayName}',
                                visualDensity: VisualDensity.compact,
                                onPressed: () => bloc.add(
                                  RotationSetupGuardUnassigned(u.id),
                                ),
                                icon: Icon(
                                  Icons.close,
                                  size: 18,
                                  color: context.colors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      InkWell(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        onTap: () => _pickGuardForSlot(context, i, slot, s),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.sm,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.add_circle_outline,
                                size: 20,
                                color: context.scheme.primary,
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Text(
                                'Add guard',
                                style: context.text.bodyMedium?.copyWith(
                                  color: context.scheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Gap.sm,
                      Row(
                        children: [
                          ChoiceChip(
                            showCheckmark: false,
                            side: BorderSide.none,
                            label: const Text('Fix here'),
                            selected: allFixed,
                            onSelected: assigned.isEmpty
                                ? null
                                : (_) {
                                    for (final u in assigned) {
                                      if (allFixed ||
                                          !s.fixedUsers.contains(u.id)) {
                                        bloc.add(
                                          RotationSetupGuardFixedToggled(u.id),
                                        );
                                      }
                                    }
                                  },
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              'Same shift every night',
                              style: context.text.bodySmall?.copyWith(
                                color: context.colors.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }(),
          ],
        ],
      );
    },
  );
}
