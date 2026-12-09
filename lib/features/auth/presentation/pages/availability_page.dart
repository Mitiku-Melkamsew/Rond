import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/clock/clock.dart';
import '../../../../core/result/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/util/run_action.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/gap.dart';
import '../../../alarms/domain/entities/my_shift.dart';
import '../../../alarms/domain/usecases/watch_my_shifts.dart';
import '../../../members/domain/entities/app_user.dart';
import '../../../places/domain/entities/guard_home_data.dart';
import '../../../places/domain/usecases/watch_guard_home.dart';
import '../../domain/usecases/set_my_availability.dart';
import '../blocs/auth_bloc.dart';
import '../blocs/auth_state.dart';
import 'availability_saved_page.dart';

enum _ReturnPreset { tomorrow, in3Days, in1Week, custom, notSure }

/// Guard availability screen covering Available, Already unavailable,
/// Unavailable return-date & reason selection, conflict preview, and save states.
class AvailabilityPage extends StatefulWidget {
  const AvailabilityPage({super.key});

  @override
  State<AvailabilityPage> createState() => _AvailabilityPageState();
}

class _AvailabilityPageState extends State<AvailabilityPage> {
  static final DateTime _notSureSentinel = DateTime.utc(2099, 1, 1);

  bool _initialized = false;
  bool _selectedUnavailable = false;
  bool _editingExisting = false;
  _ReturnPreset _preset = _ReturnPreset.in3Days;
  DateTime? _customDate;
  String? _reason = 'Travel';
  bool _saving = false;
  String? _saveError;

  static const _reasons = ['Sick', 'Travel', 'Work', 'Family', 'Other'];

  DateTime _todayLocalMidnight(CommunityTime time, DateTime now) {
    final l = time.toLocal(now);
    return DateTime.utc(l.year, l.month, l.day);
  }

  DateTime _resolvedReturnUtc(CommunityTime time, DateTime now) {
    final today = _todayLocalMidnight(time, now);
    final DateTime targetDate;
    switch (_preset) {
      case _ReturnPreset.tomorrow:
        targetDate = today.add(const Duration(days: 1));
      case _ReturnPreset.in3Days:
        targetDate = today.add(const Duration(days: 3));
      case _ReturnPreset.in1Week:
        targetDate = today.add(const Duration(days: 7));
      case _ReturnPreset.custom:
        targetDate = _customDate ?? today.add(const Duration(days: 3));
      case _ReturnPreset.notSure:
        return _notSureSentinel;
    }
    return time.instantFor(
      nightDate: targetDate,
      timeOfDay: Duration.zero,
      dayOffset: 0,
    );
  }

  Future<void> _submit({
    required bool markUnavailable,
    required DateTime? until,
    required String? reason,
    required AppUser? coordinator,
    required String? affectedSummary,
  }) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    final res = await sl<SetMyAvailability>()(
      until: markUnavailable ? until : null,
      reason: markUnavailable ? reason : null,
    );
    if (!mounted) return;
    switch (res) {
      case Ok<bool>(value: final syncedOnline):
        setState(() => _saving = false);
        context.go(
          '/availability/saved',
          extra: AvailabilitySavedArgs(
            becameAvailable: !markUnavailable,
            syncedOnline: syncedOnline,
            coordinatorName: coordinator?.displayName,
            coordinatorPhone: coordinator?.phone,
            affectedSummary: affectedSummary,
          ),
        );
      case Err<bool>(:final failure):
        setState(() {
          _saving = false;
          _saveError = failureText(failure);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    final me = auth is Authenticated ? auth.user : null;
    final time = context.read<CommunityTime>();
    final now = sl.isRegistered<Clock>()
        ? sl<Clock>().now()
        : DateTime.now().toUtc();
    final isCurrentlyUnavailable = me != null && me.isUnavailableAt(now);

    if (!_initialized && me != null) {
      _initialized = true;
      _selectedUnavailable = isCurrentlyUnavailable;
      _editingExisting = false;
      if (me.unavailableReason != null &&
          _reasons.contains(me.unavailableReason)) {
        _reason = me.unavailableReason;
      }
    }

    final shiftsStream = sl.isRegistered<WatchMyShifts>()
        ? sl<WatchMyShifts>()()
        : Stream.value(const <MyShift>[]);
    final homeStream = sl.isRegistered<WatchGuardHome>()
        ? sl<WatchGuardHome>()()
        : Stream.value(
            const GuardHomeData(
              todayShift: null,
              todayCompanions: [],
              otherPlacesSameShiftToday: [],
              upcomingShifts: [],
            ),
          );

    return StreamBuilder<List<MyShift>>(
      stream: shiftsStream,
      builder: (context, shiftsSnap) => StreamBuilder<GuardHomeData>(
        stream: homeStream,
        builder: (context, homeSnap) {
          final shifts = shiftsSnap.data ?? const <MyShift>[];
          final coordinator = homeSnap.data?.coordinator;
          final c = context.colors;

          final returnUtc = _resolvedReturnUtc(time, now);
          final returnLabel = _preset == _ReturnPreset.notSure
              ? 'Until further notice'
              : time.day(returnUtc);

          final conflicts = [
            for (final s in shifts)
              if (s.shift.end.isAfter(now) &&
                  (_preset == _ReturnPreset.notSure ||
                      s.shift.start.isBefore(returnUtc)))
                s,
          ];
          final affectedSummary = conflicts.isEmpty
              ? null
              : time.day(conflicts.first.shift.start);

          final showExistingUnavailableSummary =
              isCurrentlyUnavailable && _selectedUnavailable && !_editingExisting;

          Widget? bottomCta;
          if (_selectedUnavailable) {
            if (showExistingUnavailableSummary) {
              bottomCta = SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving
                      ? null
                      : () => _submit(
                          markUnavailable: false,
                          until: null,
                          reason: null,
                          coordinator: coordinator,
                          affectedSummary: null,
                        ),
                  child: Text(_saving ? 'Sending…' : 'I’m available again'),
                ),
              );
            } else {
              bottomCta = SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving
                      ? null
                      : () => _submit(
                          markUnavailable: true,
                          until: returnUtc,
                          reason: _reason,
                          coordinator: coordinator,
                          affectedSummary: affectedSummary,
                        ),
                  child: _saving
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox.square(
                              dimension: AppSizes.icon,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: c.muted,
                              ),
                            ),
                            Gap.sm,
                            const Text('Sending…'),
                          ],
                        )
                      : Text(
                          _saveError != null
                              ? 'Try again'
                              : 'Tell my coordinator',
                        ),
                ),
              );
            }
          } else if (isCurrentlyUnavailable) {
            bottomCta = SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving
                    ? null
                    : () => _submit(
                        markUnavailable: false,
                        until: null,
                        reason: null,
                        coordinator: coordinator,
                        affectedSummary: null,
                      ),
                child: Text(_saving ? 'Sending…' : 'I’m available again'),
              ),
            );
          }

          return AppPage(
            title: 'Availability',
            bottom: bottomCta,
            children: [
              if (_saveError != null)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: c.warningSoft,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Couldn’t save',
                        style: context.text.titleMedium?.copyWith(
                          color: c.warning,
                        ),
                      ),
                      Gap.xs,
                      Text(
                        'Your choices are kept. Check your connection and try again.',
                        style: context.text.bodyMedium?.copyWith(
                          color: c.warning,
                        ),
                      ),
                    ],
                  ),
                ),
              _AvailabilitySegmented(
                unavailableSelected: _selectedUnavailable,
                onChanged: (unavail) => setState(() {
                  _selectedUnavailable = unavail;
                  _saveError = null;
                }),
              ),
              if (!_selectedUnavailable)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: c.outline),
                  ),
                  child: Text(
                    'Can’t make your shifts? Choose Unavailable and tell your coordinator. They see it right away.',
                    style: context.text.bodyLarge?.copyWith(color: c.muted),
                  ),
                )
              else if (showExistingUnavailableSummary)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: c.warningSoft,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: c.warning.withAlpha(80)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        me.unavailableUntil!.year >= 2090
                            ? 'Unavailable until further notice'
                            : 'Unavailable until ${time.day(me.unavailableUntil!)}',
                        style: context.text.titleMedium?.copyWith(
                          color: c.warning,
                        ),
                      ),
                      if (me.unavailableReason != null ||
                          coordinator != null) ...[
                        Gap.xs,
                        Text(
                          [
                            if (me.unavailableReason != null)
                              'Reason: ${me.unavailableReason}.',
                            if (coordinator != null)
                              '${coordinator.displayName.split(' ').first} knows.',
                          ].join(' '),
                          style: context.text.bodyMedium?.copyWith(
                            color: c.warning,
                          ),
                        ),
                      ],
                      Gap.md,
                      FilledButton.tonal(
                        onPressed: () => setState(() => _editingExisting = true),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, AppSizes.pill),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                          ),
                          backgroundColor: c.surface,
                          foregroundColor: context.scheme.onSurface,
                        ),
                        child: const Text('Change return date'),
                      ),
                    ],
                  ),
                )
              else ...[
                Text(
                  'Back on',
                  style: context.text.labelMedium?.copyWith(color: c.muted),
                ),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    _OptionPill(
                      label: 'Tomorrow',
                      selected: _preset == _ReturnPreset.tomorrow,
                      onTap: () =>
                          setState(() => _preset = _ReturnPreset.tomorrow),
                    ),
                    _OptionPill(
                      label: 'In 3 days',
                      selected: _preset == _ReturnPreset.in3Days,
                      onTap: () =>
                          setState(() => _preset = _ReturnPreset.in3Days),
                    ),
                    _OptionPill(
                      label: 'In 1 week',
                      selected: _preset == _ReturnPreset.in1Week,
                      onTap: () =>
                          setState(() => _preset = _ReturnPreset.in1Week),
                    ),
                    _OptionPill(
                      label: 'Pick a date',
                      selected: _preset == _ReturnPreset.custom,
                      onTap: () async {
                        final picked = await context.push<DateTime>(
                          '/availability/pick-date',
                          extra: _customDate,
                        );
                        if (picked != null && mounted) {
                          setState(() {
                            _customDate = picked;
                            _preset = _ReturnPreset.custom;
                          });
                        }
                      },
                    ),
                    _OptionPill(
                      label: 'Not sure',
                      selected: _preset == _ReturnPreset.notSure,
                      onTap: () =>
                          setState(() => _preset = _ReturnPreset.notSure),
                    ),
                  ],
                ),
                Text(
                  returnLabel,
                  style: context.text.bodyMedium?.copyWith(color: c.muted),
                ),
                Gap.xs,
                Text(
                  'Reason, optional',
                  style: context.text.labelMedium?.copyWith(color: c.muted),
                ),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final r in _reasons)
                      _OptionPill(
                        label: r,
                        selected: _reason == r,
                        onTap: () => setState(
                          () => _reason = _reason == r ? null : r,
                        ),
                      ),
                  ],
                ),
                if (conflicts.isNotEmpty) ...[
                  Gap.xs,
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: c.warningSoft,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${conflicts.length} ${conflicts.length == 1 ? 'shift falls' : 'shifts fall'} in this time',
                          style: context.text.titleMedium?.copyWith(
                            color: c.warning,
                          ),
                        ),
                        Gap.xs,
                        Text(
                          '${time.day(conflicts.first.shift.start)} · ${time.range(conflicts.first.shift.start, conflicts.first.shift.end, showPeriod: false)}. Your coordinator will find cover.',
                          style: context.text.bodyMedium?.copyWith(
                            color: c.warning,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}

class _AvailabilitySegmented extends StatelessWidget {
  const _AvailabilitySegmented({
    required this.unavailableSelected,
    required this.onChanged,
  });

  final bool unavailableSelected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: c.outline),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentTile(
              label: 'Available',
              icon: Icons.check_rounded,
              selected: !unavailableSelected,
              bg: c.successSoft,
              fg: c.success,
              onTap: () => onChanged(false),
            ),
          ),
          Gap.xs,
          Expanded(
            child: _SegmentTile(
              label: 'Unavailable',
              selected: unavailableSelected,
              bg: c.warningSoft,
              fg: c.warning,
              onTap: () => onChanged(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentTile extends StatelessWidget {
  const _SegmentTile({
    required this.label,
    this.icon,
    required this.selected,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(AppRadius.md);
    return Material(
      color: selected ? bg : Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.minTap),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: AppSizes.icon, color: selected ? fg : c.muted),
                Gap.xs,
              ],
              Text(
                label,
                style: context.text.titleMedium?.copyWith(
                  color: selected ? fg : c.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionPill extends StatelessWidget {
  const _OptionPill({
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
    return Material(
      color: selected ? c.primary : c.surface,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.pill),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: selected ? c.primary : c.outline),
          ),
          child: Text(
            label,
            style: context.text.labelLarge?.copyWith(
              fontSize: AppFont.body,
              color: selected ? onColor(c.primary) : context.scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
