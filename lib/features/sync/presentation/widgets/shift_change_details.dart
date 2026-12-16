import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../members/domain/entities/app_user.dart';
import '../../domain/entities/shift_change.dart';

/// UPD-1: icon and label for each kind of recorded schedule change.
extension ShiftChangeKindCopy on ShiftChangeKind {
  IconData get icon => switch (this) {
    ShiftChangeKind.added => Icons.add_circle_outline,
    ShiftChangeKind.removed => Icons.remove_circle_outline,
    ShiftChangeKind.changed => Icons.edit_outlined,
    ShiftChangeKind.assigned => Icons.assignment_ind_outlined,
    ShiftChangeKind.availabilityChanged => Icons.event_busy_outlined,
  };

  String get label => switch (this) {
    ShiftChangeKind.added => 'Shift added',
    ShiftChangeKind.removed => 'Shift removed',
    ShiftChangeKind.changed => 'Shift changed',
    ShiftChangeKind.assigned => 'Shift assigned',
    ShiftChangeKind.availabilityChanged => 'Guard availability changed',
  };
}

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

  final subject = change.subjectName ?? 'A guard';
  switch (change.kind) {
    case ShiftChangeKind.assigned:
      return 'A new shift was assigned to you';
    case ShiftChangeKind.availabilityChanged:
      final until = change.newStart;
      if (until == null) return '$subject is available again';
      if (AppUser.isUnavailableForever(until)) {
        return '$subject is unavailable until further notice';
      }
      return '$subject is unavailable until ${time.day(until)}';
    case ShiftChangeKind.removed:
      return range(change.oldStart, change.oldEnd, prefix: 'Was ');
    case ShiftChangeKind.added:
      return range(change.newStart, change.newEnd, prefix: 'Now ');
    case ShiftChangeKind.changed:
      return '${range(change.oldStart, change.oldEnd, prefix: 'Was ')}\n'
          '${range(change.newStart, change.newEnd, prefix: 'Now ')}';
  }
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
