import 'package:drift/drift.dart';

import '../../../../core/data/app_database.dart';
import '../../domain/entities/announcement.dart';
import '../models/announcement_model.dart';

abstract interface class AnnouncementsLocalDataSource {
  Stream<List<Announcement>> watchAnnouncements();
}

class DriftAnnouncementsLocalDataSource
    implements AnnouncementsLocalDataSource {
  DriftAnnouncementsLocalDataSource(this._db);
  final AppDatabase _db;

  @override
  Stream<List<Announcement>> watchAnnouncements() =>
      (_db.select(_db.announcements)
            ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .watch()
          .map((rows) => [for (final r in rows) AnnouncementModel.fromRow(r)]);
}
