import '../../../core/time/community_time.dart';
import '../../../core/time/time_formatter.dart';
import '../../schedule/domain/shift.dart';

String formatShiftRange(CommunityTime time, Shift s) =>
    TimeFormatter.range(time.toLocal(s.start), time.toLocal(s.end));
