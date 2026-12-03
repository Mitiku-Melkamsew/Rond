import '../../../announcements/domain/entities/announcement.dart';
import '../../../schedule/domain/entities/time_range.dart';
import 'place_duty.dart';

class PlaceDetailData {
  const PlaceDetailData({
    required this.duty,
    required this.announcements,
    this.hasGeneratedSchedule = false,
    this.uncoveredCount = 0,
    this.firstGapNight,
    this.firstGapRange,
  });

  final PlaceDuty? duty;
  final List<Announcement> announcements;
  final bool hasGeneratedSchedule;
  final int uncoveredCount;
  final DateTime? firstGapNight;
  final TimeRange? firstGapRange;
}
