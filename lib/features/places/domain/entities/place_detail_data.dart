import '../../../announcements/domain/entities/announcement.dart';
import 'place_duty.dart';

class PlaceDetailData {
  const PlaceDetailData({required this.duty, required this.announcements});

  final PlaceDuty? duty;
  final List<Announcement> announcements;
}
