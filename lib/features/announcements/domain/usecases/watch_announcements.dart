import '../entities/announcement.dart';
import '../repositories/announcements_repository.dart';

class WatchAnnouncements {
  WatchAnnouncements(this._repo);
  final AnnouncementsRepository _repo;

  Stream<List<Announcement>> call() => _repo.watchAnnouncements();
}
