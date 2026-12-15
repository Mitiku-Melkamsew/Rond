import 'package:flutter/material.dart';

import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/shift_change.dart';

String formatShiftChangeDetails(
  ShiftChange change,
  CommunityTime time, {
  bool showPeriod = true,
}) {
  String range(DateTime? start, DateTime? end, {required String prefix}) {
    if (start == null || end == null) return '$prefix—';
    return '$prefix${time.day(start)} · '
        '${time.range(start, end, showPeriod: showPeriod)}';
  }

  return switch (change.kind) {
    ShiftChangeKind.assigned => 'A new shift was assigned to you',
    ShiftChangeKind.availabilityChanged =>
      '${change.subjectName ?? 'A guard'} ${change.newStart == null
          ? 'is available again'
          : change.newStart!.year >= 2090
          ? 'is unavailable until further notice'
          : 'is unavailable until ${time.day(change.newStart!)}'}',
    ShiftChangeKind.removed => range(
      change.oldStart,
      change.oldEnd,
      prefix: 'Was ',
    ),
    ShiftChangeKind.added => range(
      change.newStart,
      change.newEnd,
      prefix: 'Now ',
    ),
    ShiftChangeKind.changed =>
      '${range(change.oldStart, change.oldEnd, prefix: 'Was ')}\n'
          '${range(change.newStart, change.newEnd, prefix: 'Now ')}',
  };
}

class ShiftChangeDetails extends StatelessWidget {
  const ShiftChangeDetails({
    super.key,
    required this.change,
    required this.time,
    this.style,
    this.showPeriod = true,
  });

  final ShiftChange change;
  final CommunityTime time;
  final TextStyle? style;
  final bool showPeriod;

  @override
  Widget build(BuildContext context) => Text(
    formatShiftChangeDetails(change, time, showPeriod: showPeriod),
    style:
        style ?? context.text.bodyMedium?.copyWith(color: context.colors.muted),
  );
}
