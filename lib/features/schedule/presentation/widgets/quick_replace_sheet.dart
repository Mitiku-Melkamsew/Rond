import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/text/name_casing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_tile.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/guard_avatar.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../members/domain/entities/app_user.dart';
import '../../domain/entities/affected_guard.dart';
import '../../domain/entities/shift.dart';
import '../blocs/edit_shift_bloc.dart';
import '../blocs/edit_shift_event.dart';
import '../blocs/edit_shift_state.dart';

class QuickReplaceOutcome {
  const QuickReplaceOutcome({
    required this.shiftId,
    required this.previousGuardIds,
    required this.rows,
  });

  final String shiftId;
  final List<String> previousGuardIds;
  final List<AffectedRow> rows;
}

Future<QuickReplaceOutcome?> showQuickReplaceSheet(
  BuildContext context, {
  required String placeId,
  required Shift shift,
  AppUser? replacing,
}) => showModalBottomSheet<QuickReplaceOutcome>(
  context: context,
  isScrollControlled: true,
  builder: (_) => BlocProvider(
    create: (_) => sl<EditShiftBloc>()..add(EditShiftStarted(shift.id)),
    child: QuickReplaceSheet(
      placeId: placeId,
      shift: shift,
      replacing: replacing,
    ),
  ),
);

/// Screenshot 1 ("Sara can't come"): tap a free or conflicting guard to cover, or leave empty.
class QuickReplaceSheet extends StatefulWidget {
  const QuickReplaceSheet({
    super.key,
    required this.placeId,
    required this.shift,
    this.replacing,
  });

  final String placeId;
  final Shift shift;
  final AppUser? replacing;

  @override
  State<QuickReplaceSheet> createState() => _QuickReplaceSheetState();
}

class _QuickReplaceSheetState extends State<QuickReplaceSheet> {
  String _query = '';
  List<String>? _initialGuardIds;
  AppUser? _pickedGuard;

  int _shiftsThisWeek(
    String userId,
    List<Shift> allShifts,
    CommunityTime time,
    DateTime referenceUtc,
  ) {
    final localRef = time.toLocal(referenceUtc);
    final weekStart = DateTime(
      localRef.year,
      localRef.month,
      localRef.day - (localRef.weekday - 1),
    );
    final weekEnd = weekStart.add(const Duration(days: 7));
    var count = 0;
    for (final s in allShifts) {
      if (!s.guardIds.contains(userId)) continue;
      final localStart = time.toLocal(s.start);
      if (!localStart.isBefore(weekStart) && localStart.isBefore(weekEnd)) {
        count++;
      }
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final time = context.read<CommunityTime>();
    final c = context.colors;
    final replacing = widget.replacing;
    final timeRange = time.range(widget.shift.start, widget.shift.end);

    return BlocConsumer<EditShiftBloc, EditShiftState>(
      listenWhen: (a, b) => a.affected == null && b.affected != null,
      listener: (context, s) {
        final baseIds = _initialGuardIds ?? widget.shift.guardIds;
        final rows = <AffectedRow>[
          if (_pickedGuard != null)
            AffectedRow(
              name: _pickedGuard!.displayName,
              phone: _pickedGuard!.phone,
              description: 'Covers $timeRange',
            ),
          if (replacing != null && _pickedGuard?.id != replacing.id)
            AffectedRow(
              name: replacing.displayName,
              phone: replacing.phone,
              description: "Can't come",
            ),
        ];
        Navigator.pop(
          context,
          QuickReplaceOutcome(
            shiftId: widget.shift.id,
            previousGuardIds: baseIds,
            rows: rows.isNotEmpty ? rows : s.affected!,
          ),
        );
      },
      builder: (context, s) {
        final d = s.data;
        if (d != null && _initialGuardIds == null && d.shift != null) {
          _initialGuardIds = d.shift!.guardIds;
        }
        final bloc = context.read<EditShiftBloc>();
        final title = replacing != null
            ? "${replacing.displayName} can't come"
            : 'Add a guard';
        final subtitle = '$timeRange · tap a guard to cover';

        final candidates = <_GuardOption>[];
        if (d != null) {
          final hereIds = {
            for (final m in d.memberships)
              if (m.placeId == widget.placeId && m.isGuard) m.userId,
          };
          final q = _query.trim().toLowerCase();
          for (final u in d.users) {
            if (!u.isActive) continue;
            if (u.id == replacing?.id || widget.shift.guardIds.contains(u.id)) {
              continue;
            }
            final otherMembership = hereIds.contains(u.id)
                ? null
                : d.memberships
                      .where((m) => m.userId == u.id && m.isGuard)
                      .firstOrNull;
            if (!hereIds.contains(u.id) && otherMembership == null) continue;
            final homePlace = otherMembership == null
                ? null
                : NameCasing.titleCase(
                    d.placeNames[otherMembership.placeId] ?? '',
                  );
            if (q.isNotEmpty &&
                !u.displayName.toLowerCase().contains(q) &&
                !u.phone.contains(_query.trim()) &&
                !(homePlace?.toLowerCase().contains(q) ?? false)) {
              continue;
            }
            Shift? conflict;
            for (final other in d.allShifts) {
              if (other.id == widget.shift.id) continue;
              if (!other.guardIds.contains(u.id)) continue;
              if (other.start.isBefore(widget.shift.end) &&
                  other.end.isAfter(widget.shift.start)) {
                conflict = other;
                break;
              }
            }
            candidates.add(
              _GuardOption(
                user: u,
                isMemberHere: hereIds.contains(u.id),
                homePlace: homePlace,
                conflict: conflict,
                conflictPlace: conflict == null
                    ? null
                    : NameCasing.titleCase(
                        d.placeNames[conflict.placeId] ?? '',
                      ),
                shiftsThisWeek: _shiftsThisWeek(
                  u.id,
                  d.allShifts,
                  time,
                  widget.shift.start,
                ),
              ),
            );
          }
          candidates.sort((a, b) {
            final scoreA =
                (a.conflict != null ? 2 : 0) + (a.isMemberHere ? 0 : 1);
            final scoreB =
                (b.conflict != null ? 2 : 0) + (b.isMemberHere ? 0 : 1);
            if (scoreA != scoreB) return scoreA.compareTo(scoreB);
            return a.shiftsThisWeek.compareTo(b.shiftsThisWeek);
          });
        }

        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          child: AppSheet(
            header: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: context.text.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle,
                  style: context.text.bodyMedium?.copyWith(color: c.muted),
                ),
              ],
            ),
            children: [
              Gap.md,
              AppTextField(
                label: 'Search guards',
                asSearch: true,
                onChanged: (v) => setState(() => _query = v),
              ),
              if (s.error != null) ...[
                Gap.sm,
                InfoBanner(s.error!, tone: Tone.danger),
              ],
              Gap.sm,
              Flexible(
                child: s.loading
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                        child: SkeletonList(count: 3),
                      )
                    : candidates.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xl,
                        ),
                        child: Text(
                          'No matching active guards.',
                          textAlign: TextAlign.center,
                          style: context.text.bodyMedium?.copyWith(
                            color: c.muted,
                          ),
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: candidates.length,
                        itemBuilder: (_, i) {
                          final opt = candidates[i];
                          final Widget sub;
                          if (opt.conflict != null) {
                            sub = Text(
                              'On duty at ${opt.conflictPlace}, ${time.range(opt.conflict!.start, opt.conflict!.end)}',
                              style: context.text.bodyMedium?.copyWith(
                                color: c.warning,
                              ),
                            );
                          } else {
                            final detail = opt.homePlace != null
                                ? 'from ${opt.homePlace}'
                                : '${opt.shiftsThisWeek} ${opt.shiftsThisWeek == 1 ? 'shift' : 'shifts'} this week';
                            sub = Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: 'Free',
                                    style: context.text.bodyMedium?.copyWith(
                                      color: c.success,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  TextSpan(
                                    text: ' · $detail',
                                    style: context.text.bodyMedium?.copyWith(
                                      color: c.muted,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                          return AppTile(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.sm,
                              horizontal: AppSpacing.xs,
                            ),
                            leading: GuardAvatar(name: opt.user.displayName),
                            title: opt.user.displayName,
                            subtitleWidget: sub,
                            onTap: s.saving || s.readOnly
                                ? null
                                : () {
                                    _pickedGuard = opt.user;
                                    bloc.add(
                                      EditShiftQuickReplaced(
                                        removeGuardId: replacing?.id,
                                        addGuardId: opt.user.id,
                                      ),
                                    );
                                  },
                          );
                        },
                      ),
              ),
              if (replacing != null)
                TextButton(
                  onPressed: s.saving || s.readOnly
                      ? null
                      : () {
                          _pickedGuard = null;
                          bloc.add(
                            EditShiftQuickReplaced(removeGuardId: replacing.id),
                          );
                        },
                  child: const Text('Leave it empty'),
                ),
              TextButton(
                onPressed: () {
                  final time = context.read<CommunityTime>();
                  final localShift = time.toLocal(
                    widget.shift.start.subtract(const Duration(hours: 12)),
                  );
                  final nightDate =
                      '${localShift.year.toString().padLeft(4, '0')}-${localShift.month.toString().padLeft(2, '0')}-${localShift.day.toString().padLeft(2, '0')}';
                  final router = GoRouter.of(context);
                  Navigator.pop(context);
                  router.push(
                    '/manage/place/${widget.placeId}/night?date=$nightDate',
                  );
                },
                style: TextButton.styleFrom(foregroundColor: c.muted),
                child: const Text('Edit night shifts & times'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GuardOption {
  const _GuardOption({
    required this.user,
    required this.isMemberHere,
    required this.homePlace,
    required this.conflict,
    required this.conflictPlace,
    required this.shiftsThisWeek,
  });

  final AppUser user;
  final bool isMemberHere;
  final String? homePlace;
  final Shift? conflict;
  final String? conflictPlace;
  final int shiftsThisWeek;
}
