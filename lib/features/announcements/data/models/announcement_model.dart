import '../../../../core/data/app_database.dart';
import '../../domain/entities/announcement.dart';

abstract final class AnnouncementModel {
  static Announcement fromRow(AnnouncementRow r) => Announcement(
    id: r.id,
    placeId: r.placeId,
    title: r.title,
    body: r.body,
    createdAt: r.createdAt.toUtc(),
  );
}
