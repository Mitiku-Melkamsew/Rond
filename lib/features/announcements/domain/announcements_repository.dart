import 'announcement.dart';

abstract interface class AnnouncementsRepository {
  Stream<List<Announcement>> watchAnnouncements();
}
