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
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/guard_avatar.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../../core/widgets/time_pickers.dart';
import '../../../places/domain/entities/slot.dart';
import '../../../places/presentation/widgets/slot_labels.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../../domain/entities/night_rotation_planner.dart';
import '../blocs/rotation_setup_bloc.dart';
import '../blocs/rotation_setup_event.dart';
import '../blocs/rotation_setup_state.dart';
import '../widgets/night_timeline_widgets.dart';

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

  void _showTimesSharedUndo(List<NightShiftDraft> previous) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: const Text('Times shared equally'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            if (!mounted) return;
            setState(() => _drafts = previous);
          },
        ),
      ),
    );
  }

  void _addShift() {
    final cur = _drafts;
    if (cur == null || cur.isEmpty) return;
    final previous = List<NightShiftDraft>.of(cur);
    setState(() {
      _drafts = _planner.splitEqually(current: cur, count: cur.length + 1);
    });
    _showTimesSharedUndo(previous);
  }

  void _removeShift(int index) {
    final cur = _drafts;
    if (cur == null || cur.length <= 1) return;
    final previous = List<NightShiftDraft>.of(cur);
    final start = draftStartMinutes(cur.first);
    final end = draftsEndMinutes(cur);
    final next = [...cur]..removeAt(index);
    setState(() {
      _drafts = _planner.fitToWindow(
        current: next,
        startMinutes: start,
        endMinutes: end,
      );
    });
    _showTimesSharedUndo(previous);
  }

  void _dragBoundary(int boundary, int deltaMinutes) {
    final cur = _drafts;
    if (cur == null || cur.isEmpty) return;
    final target = (boundary >= cur.length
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
    final now = sl.isRegistered<Clock>()
        ? sl<Clock>().now()
        : DateTime.now().toUtc();
    final time = context.read<CommunityTime?>();
    var query = '';
    var filter = _AssignFilter.unassigned;

    final chosen = await showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final unassigned = [
            for (final g in s.activeGuards)
              if (!s.slotByUser.containsKey(g.user.id) &&
                  !g.user.isUnavailableAt(now))
                g,
          ];
          final otherShifts = [
            for (final g in s.activeGuards)
              if (s.slotByUser[g.user.id] != null &&
                  s.slotByUser[g.user.id] != slot.id &&
                  !g.user.isUnavailableAt(now))
                g,
          ];
          final unavailable = [
            for (final g in s.activeGuards)
              if (g.user.isUnavailableAt(now)) g,
          ];

          final baseList = switch (filter) {
            _AssignFilter.unassigned => unassigned,
            _AssignFilter.otherShifts => otherShifts,
            _AssignFilter.unavailable => unavailable,
          };
          final filtered = [
            for (final g in baseList)
              if (query.isEmpty ||
                  g.user.displayName.toLowerCase().contains(query) ||
                  g.user.phone.contains(query))
                g,
          ];

          final slotIndexById = {
            for (var i = 0; i < s.slots.length; i++) s.slots[i].id: i,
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
                  onChanged: (v) =>
                      setSheetState(() => query = v.toLowerCase().trim()),
                ),
                Gap.sm,
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterPill(
                        label: 'Unassigned\n${unassigned.length}',
                        selected: filter == _AssignFilter.unassigned,
                        onTap: () => setSheetState(
                          () => filter = _AssignFilter.unassigned,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        label: 'Other shifts\n${otherShifts.length}',
                        selected: filter == _AssignFilter.otherShifts,
                        onTap: () => setSheetState(
                          () => filter = _AssignFilter.otherShifts,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        label: 'Unavailable\n${unavailable.length}',
                        selected: filter == _AssignFilter.unavailable,
                        onTap: () => setSheetState(
                          () => filter = _AssignFilter.unavailable,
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
                            final g = filtered[i];
                            final otherId = s.slotByUser[g.user.id];
                            final otherIdx = otherId != null
                                ? slotIndexById[otherId]
                                : null;
                            final subtitle = filter == _AssignFilter.unavailable
                                ? (g.user.unavailableUntil != null
                                      ? 'Back ${time != null ? time.day(g.user.unavailableUntil!) : TimeFormatter.day(g.user.unavailableUntil!)}'
                                      : 'Unavailable')
                                : otherIdx != null
                                ? 'On Shift ${otherIdx + 1}'
                                : 'Unassigned';
                            final chipText = switch (filter) {
                              _AssignFilter.unassigned => 'Unassigned',
                              _AssignFilter.otherShifts => 'Move here',
                              _AssignFilter.unavailable => 'Unavailable',
                            };
                            final chipTone = switch (filter) {
                              _AssignFilter.unassigned => Tone.warning,
                              _AssignFilter.otherShifts => Tone.success,
                              _AssignFilter.unavailable => Tone.warning,
                            };

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: AppCard(
                                onTap: () => Navigator.pop(ctx, g.user.id),
                                child: Row(
                                  children: [
                                    GuardAvatar(name: g.user.displayName),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            g.user.displayName,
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
                    _AssignFilter.unassigned =>
                      'Tap a guard to assign. This closes.',
                    _AssignFilter.otherShifts =>
                      'Moves the guard to Shift ${slotIndex + 1}.',
                    _AssignFilter.unavailable => 'You can still assign them.',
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
  Widget build(BuildContext context) =>
      BlocConsumer<RotationSetupBloc, RotationSetupState>(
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
            context.push(
              '/manage/place/$placeId/rotation/preview',
              extra: lineup,
            );
          }
        },
        builder: (context, s) {
          if (s.loading) {
            return const AppPage(
              title: 'Rotation',
              children: [SkeletonList()],
            );
          }
          final bloc = context.read<RotationSetupBloc>();
          final slots = s.slots;
          final activeGuards = s.activeGuards;
          final guardById = {for (final g in activeGuards) g.user.id: g.user};

          if (_step == 0) {
            _ensureDrafts(slots);
            final drafts = _drafts!;
            final totalMinutes = drafts.isEmpty
                ? 0
                : draftsEndMinutes(drafts) - draftStartMinutes(drafts.first);
            final canAddShift =
                drafts.isNotEmpty && totalMinutes ~/ (drafts.length + 1) >= 30;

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
                            : () => bloc.add(RotationSetupSlotsApplied(drafts)),
                        child: s.saving
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Next: Day 1 guards'),
                      ),
                    ),
                  ],
                ),
              ),
              children: [
                const OfflineBanner(),
                for (var i = 0; i < drafts.length; i++) ...[
                  _RotationShiftRow(
                    index: i,
                    total: drafts.length,
                    draft: drafts[i],
                    onPickBoundary: () => _pickBoundary(i),
                    onDelete: () => _removeShift(i),
                  ),
                  if (i < drafts.length - 1)
                    NightBoundaryHandle(
                      tooltip: 'Drag to move this time',
                      onDrag: (delta) => _dragBoundary(i + 1, delta),
                    ),
                ],
                if (drafts.isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => _pickBoundary(drafts.length),
                      child: Text(
                        nightMinuteLabel(draftsEndMinutes(drafts)),
                      ),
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
                            : () => bloc.add(
                                const RotationSetupGenerateRequested(),
                              ),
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
                    onPressed: () =>
                        context.push('/manage/place/$placeId/members'),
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
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  GuardAvatar(name: u.displayName, size: 28),
                                  const SizedBox(width: 10),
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
                            onTap: () =>
                                _pickGuardForSlot(context, i, slot, s),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.add_circle_outline,
                                    size: 20,
                                    color: context.scheme.primary,
                                  ),
                                  const SizedBox(width: 10),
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
                                label: const Text('Fix here'),
                                selected: allFixed,
                                onSelected: assigned.isEmpty
                                    ? null
                                    : (_) {
                                        for (final u in assigned) {
                                          if (allFixed ||
                                              !s.fixedUsers.contains(u.id)) {
                                            bloc.add(
                                              RotationSetupGuardFixedToggled(
                                                u.id,
                                              ),
                                            );
                                          }
                                        }
                                      },
                              ),
                              const SizedBox(width: 10),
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

enum _AssignFilter { unassigned, otherShifts, unavailable }

class _FilterPill extends StatelessWidget {
  const _FilterPill({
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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

class _RotationShiftRow extends StatelessWidget {
  const _RotationShiftRow({
    required this.index,
    required this.total,
    required this.draft,
    required this.onPickBoundary,
    required this.onDelete,
  });

  final int index;
  final int total;
  final NightShiftDraft draft;
  final VoidCallback onPickBoundary;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final start = draftStartMinutes(draft);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 74,
            child: InkWell(
              onTap: onPickBoundary,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      nightMinuteLabel(start),
                      style: context.text.titleMedium,
                    ),
                    Text(
                      nightDurationLabel(draft.durationMinutes),
                      style: context.text.bodySmall?.copyWith(
                        color: context.colors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(
            width: 18,
            child: Center(
              child: Container(width: 2, color: context.colors.outline),
            ),
          ),
          Gap.xs,
          Expanded(
            child: AppCard(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Shift ${index + 1}',
                      style: context.text.titleMedium,
                    ),
                  ),
                  if (total > 1)
                    IconButton(
                      tooltip: 'Delete shift',
                      icon: Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: context.colors.danger,
                      ),
                      onPressed: onDelete,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
