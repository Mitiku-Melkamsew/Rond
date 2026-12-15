import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/clock/clock.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_tile.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/guard_avatar.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../../core/widgets/time_pickers.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../../domain/entities/night_rotation_planner.dart';
import '../blocs/night_editor_bloc.dart';
import '../blocs/night_editor_event.dart';
import '../blocs/night_editor_state.dart';
import '../widgets/shift_timeline.dart';

/// SHF-2: one simple, vertical night editor.
///
/// The whole night is one timeline. Dragging a boundary moves the shifts on
/// either side together, so there are never gaps or overlapping shifts.
class NightEditorPage extends StatelessWidget {
  const NightEditorPage({
    super.key,
    required this.placeId,
    required this.night,
  });

  final String placeId;
  final DateTime night;

  @override
  Widget build(BuildContext context) {
    final normalized = DateTime.utc(night.year, night.month, night.day);
    return BlocProvider(
      create: (_) =>
          sl<NightEditorBloc>(param1: placeId, param2: normalized)
            ..add(NightEditorStarted(placeId: placeId, night: normalized)),
      child: const _NightEditorView(),
    );
  }
}

class _NightEditorView extends StatelessWidget {
  const _NightEditorView();

  Future<void> _pickGuards(
    BuildContext context,
    NightEditorState s,
    int index,
  ) async {
    final d = s.data;
    if (d == null) return;
    final bloc = context.read<NightEditorBloc>();
    var query = '';
    var showAllPlaces = false;
    var filter = _NightGuardFilter.unassigned;
    final now = sl<Clock>().now();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: BlocBuilder<NightEditorBloc, NightEditorState>(
          builder: (ctx, cur) {
            final assigned = cur.drafts[index].guardIds;
            return StatefulBuilder(
              builder: (ctx, setSheetState) {
                final guards = [
                  ...d.activeGuards,
                  for (final user in d.otherGuards)
                    if (showAllPlaces ||
                        cur.drafts.any(
                          (draft) => draft.guardIds.contains(user.id),
                        ))
                      user,
                ];
                final assignedElsewhere = {
                  for (var i = 0; i < cur.drafts.length; i++)
                    if (i != index) ...cur.drafts[i].guardIds,
                };
                final assignedAnywhere = {
                  for (final draft in cur.drafts) ...draft.guardIds,
                };
                final unassigned = [
                  for (final user in guards)
                    if (!assignedAnywhere.contains(user.id) &&
                        !user.isUnavailableAt(now))
                      user,
                ];
                final otherShifts = [
                  for (final user in guards)
                    if (assignedElsewhere.contains(user.id) &&
                        !assigned.contains(user.id) &&
                        !user.isUnavailableAt(now))
                      user,
                ];
                final unavailable = [
                  for (final user in guards)
                    if (user.isUnavailableAt(now)) user,
                ];
                final thisShift = [
                  for (final user in guards)
                    if (assigned.contains(user.id)) user,
                ];
                final candidates = switch (filter) {
                  _NightGuardFilter.unassigned => unassigned,
                  _NightGuardFilter.otherShifts => otherShifts,
                  _NightGuardFilter.unavailable => unavailable,
                  _NightGuardFilter.thisShift => thisShift,
                };
                final filtered = [
                  for (final u in candidates)
                    if (query.isEmpty ||
                        u.displayName.toLowerCase().contains(query) ||
                        u.phone.contains(query))
                      u,
                ];
                final noPlaceGuards =
                    d.activeGuards.isEmpty && !showAllPlaces && query.isEmpty;
                return ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(ctx).height * 0.78,
                  ),
                  child: AppSheet(
                    title: 'Add guard',
                    subtitle:
                        'Shift ${index + 1} · ${assigned.length} of 3 guards',
                    children: [
                      AppTextField(
                        label: 'Search guards',
                        asSearch: true,
                        onChanged: (v) =>
                            setSheetState(() => query = v.toLowerCase().trim()),
                      ),
                      Gap.sm,
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _NightGuardFilterChip(
                              label: 'Unassigned ${unassigned.length}',
                              selected: filter == _NightGuardFilter.unassigned,
                              onTap: () => setSheetState(
                                () => filter = _NightGuardFilter.unassigned,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            _NightGuardFilterChip(
                              label: 'Other shifts ${otherShifts.length}',
                              selected: filter == _NightGuardFilter.otherShifts,
                              onTap: () => setSheetState(
                                () => filter = _NightGuardFilter.otherShifts,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            _NightGuardFilterChip(
                              label: 'Unavailable ${unavailable.length}',
                              selected: filter == _NightGuardFilter.unavailable,
                              onTap: () => setSheetState(
                                () => filter = _NightGuardFilter.unavailable,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            _NightGuardFilterChip(
                              label: 'This shift ${thisShift.length}',
                              selected: filter == _NightGuardFilter.thisShift,
                              onTap: () => setSheetState(
                                () => filter = _NightGuardFilter.thisShift,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Gap.sm,
                      FilterChip(
                        avatar: const Icon(Icons.public, size: 18),
                        label: const Text('From all places'),
                        selected: showAllPlaces,
                        onSelected: (value) =>
                            setSheetState(() => showAllPlaces = value),
                      ),
                      Gap.sm,
                      Flexible(
                        child: filtered.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                child: Text(
                                  noPlaceGuards
                                      ? 'No guards from this place. Select From all places to include others.'
                                      : 'No guards match that search.',
                                ),
                              )
                            : ListView.builder(
                                shrinkWrap: true,
                                itemCount: filtered.length,
                                itemBuilder: (_, i) {
                                  final u = filtered[i];
                                  final selected = assigned.contains(u.id);
                                  final onOtherShift = assignedElsewhere
                                      .contains(u.id);
                                  final full = assigned.length >= 3;
                                  final home = d.homePlaceByUser[u.id];
                                  return AppTile(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: AppSpacing.xs,
                                    ),
                                    leading: GuardAvatar(name: u.displayName),
                                    title: u.displayName,
                                    subtitle: home == null || home.isEmpty
                                        ? (d.activeGuards.any(
                                                (guard) => guard.id == u.id,
                                              )
                                              ? u.phone
                                              : '${u.phone} · From all places')
                                        : '${u.phone} · from $home',
                                    trailing: selected
                                        ? Icon(
                                            Icons.check_circle,
                                            color: ctx.scheme.primary,
                                          )
                                        : onOtherShift
                                        ? const StatusChip(
                                            'Move here',
                                            tone: Tone.success,
                                          )
                                        : Icon(
                                            full
                                                ? Icons.block
                                                : Icons.circle_outlined,
                                            color: ctx.colors.muted,
                                          ),
                                    onTap: selected || !full
                                        ? () => bloc.add(
                                            NightEditorGuardToggled(
                                              index,
                                              u.id,
                                            ),
                                          )
                                        : null,
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context, NightEditorBloc bloc) async {
    final ok = await confirmDialog(
      context,
      title: 'Reset this night?',
      message:
          'Guards return to the rotation and the changes to this night are lost.',
      confirmLabel: 'Reset night',
      danger: true,
    );
    if (ok) bloc.add(const NightEditorResetRequested());
  }

  Future<void> _pickBoundary(
    BuildContext context,
    NightEditorState s,
    int boundary,
  ) async {
    if (s.drafts.isEmpty) return;
    final minutes = boundary >= s.drafts.length
        ? _endMinutes(s.drafts)
        : _startMinutes(s.drafts[boundary]);
    final initial = TimeOfDay(hour: (minutes ~/ 60) % 24, minute: minutes % 60);
    final picked = await showAppTimePicker(context, initialTime: initial);
    if (picked == null || !context.mounted) return;
    context.read<NightEditorBloc>().add(
      NightEditorBoundaryPicked(boundary, picked),
    );
  }

  Future<void> _showSaveScopeSheet(
    BuildContext context,
    NightEditorBloc bloc,
    String nightLabel,
    int shiftCount,
  ) async {
    final shiftWord = shiftCount == 1 ? 'shift' : 'shifts';
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => AppSheet(
        title: 'Save changes',
        subtitle: '$nightLabel · $shiftCount $shiftWord',
        children: [
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              bloc.add(const NightEditorSaved(applyForward: false));
            },
            child: const Text('This night only'),
          ),
          Gap.xs,
          OutlinedButton(
            onPressed: () {
              Navigator.pop(ctx);
              bloc.add(const NightEditorSaved(applyForward: true));
            },
            child: const Text('This night and coming nights'),
          ),
          Gap.sm,
          Text(
            'This night only is recommended. Coming nights keep the guards '
            'they have now.',
            style: ctx.text.bodySmall?.copyWith(color: ctx.colors.muted),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final time = context.read<CommunityTime>();
    return BlocConsumer<NightEditorBloc, NightEditorState>(
      listenWhen: (a, b) => !a.saved && b.saved,
      listener: (context, _) => context.pop(),
      builder: (context, s) {
        if (s.loading || s.data == null) {
          return const AppPage(title: 'Edit night', children: [SkeletonList()]);
        }
        final d = s.data!;
        final bloc = context.read<NightEditorBloc>();
        final userNames = {for (final u in d.allUsers) u.id: u.displayName};
        final nightLabel = time.day(
          time.instantFor(
            nightDate: s.night,
            timeOfDay: const Duration(hours: 18),
            dayOffset: 0,
          ),
        );
        final canAddShift =
            s.drafts.isNotEmpty && s.drafts.last.durationMinutes >= 60;

        return AppPage(
          title: 'Edit night',
          headingSubtitle: '${d.place.displayName} · $nightLabel',
          actions: [
            PopupMenuButton<String>(
              tooltip: 'Night actions',
              onSelected: (value) {
                if (value == 'reset') _confirmReset(context, bloc);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'reset', child: Text('Reset this night')),
              ],
            ),
          ],
          bottom: OnlineBuilder(
            builder: (_, online) => FilledButton(
              onPressed: s.saving || !online
                  ? null
                  : () => _showSaveScopeSheet(
                      context,
                      bloc,
                      nightLabel,
                      s.drafts.length,
                    ),
              child: s.saving
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
          ),
          children: [
            const OfflineBanner(),
            if (s.error != null) InfoBanner(s.error!, tone: Tone.danger),
            for (final w in s.conflictWarnings)
              InfoBanner(w, tone: Tone.warning),
            SectionLabel('Shifts (${s.drafts.length})'),
            ShiftTimeline(
              drafts: s.drafts,
              onNudge: (boundary, delta) =>
                  bloc.add(NightEditorBoundaryDragged(boundary, delta)),
              onPickBoundary: (boundary) => _pickBoundary(context, s, boundary),
              cardBuilder: (context, i, minHeight) => ShiftTimelineCard(
                minHeight: minHeight,
                title: 'Shift ${i + 1}',
                subtitle: shiftRangeLabel(s.drafts[i]),
                onDelete: s.drafts.length > 1
                    ? () => bloc.add(NightEditorShiftRemoved(i))
                    : null,
                child: _GuardsBlock(
                  index: i,
                  draft: s.drafts[i],
                  userNames: userNames,
                  onPickGuards: () => _pickGuards(context, s, i),
                ),
              ),
            ),
            Gap.xs,
            OutlinedButton.icon(
              onPressed: canAddShift
                  ? () => bloc.add(const NightEditorShiftAdded())
                  : null,
              icon: const Icon(Icons.add),
              label: const Text('Add shift'),
            ),
            Text(
              canAddShift
                  ? 'New shifts are added at the end. Drag boundaries to adjust times.'
                  : 'The last shift needs at least 60 minutes to add another.',
              textAlign: TextAlign.center,
              style: context.text.bodySmall?.copyWith(
                color: context.colors.muted,
              ),
            ),
          ],
        );
      },
    );
  }
}

enum _NightGuardFilter { unassigned, otherShifts, unavailable, thisShift }

class _NightGuardFilterChip extends StatelessWidget {
  const _NightGuardFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => FilterChip(
    label: Text(label),
    selected: selected,
    onSelected: (_) => onTap(),
  );
}

class _GuardsBlock extends StatelessWidget {
  const _GuardsBlock({
    required this.index,
    required this.draft,
    required this.userNames,
    required this.onPickGuards,
  });

  final int index;
  final NightShiftDraft draft;
  final Map<String, String> userNames;
  final VoidCallback onPickGuards;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<NightEditorBloc>();
    if (draft.guardIds.isEmpty) {
      return InkWell(
        onTap: onPickGuards,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'No guard · tap to add',
                  style: context.text.bodyMedium?.copyWith(
                    color: context.colors.danger,
                  ),
                ),
              ),
              Icon(
                Icons.add_circle_outline,
                color: context.colors.danger,
                size: AppSizes.icon,
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            for (final gid in draft.guardIds)
              InputChip(
                avatar: GuardAvatar(name: userNames[gid] ?? '?', size: 24),
                label: Text(userNames[gid] ?? '?'),
                onPressed: onPickGuards,
                onDeleted: () => bloc.add(NightEditorGuardToggled(index, gid)),
              ),
          ],
        ),
        if (draft.guardIds.length < 3)
          TextButton.icon(
            onPressed: onPickGuards,
            icon: const Icon(Icons.add),
            label: const Text('Add guard'),
          ),
      ],
    );
  }
}

int _startMinutes(NightShiftDraft d) =>
    d.startDayOffset * 1440 + d.startTime.inMinutes;

int _endMinutes(List<NightShiftDraft> drafts) =>
    _startMinutes(drafts.last) + drafts.last.durationMinutes;
