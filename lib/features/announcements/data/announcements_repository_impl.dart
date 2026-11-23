import 'package:drift/drift.dart';

import '../../../core/data/app_database.dart';
import '../domain/announcement.dart';
import '../domain/announcements_repository.dart';

class AnnouncementsRepositoryImpl implements AnnouncementsRepository {
  AnnouncementsRepositoryImpl(this._db);
  final AppDatabase _db;

  @override
  Stream<List<Announcement>> watchAnnouncements() =>
      (_db.select(
        _db.announcements,
      )..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch().map(
        (rows) => [
          for (final r in rows)
            Announcement(
              id: r.id,
              placeId: r.placeId,
              title: r.title,
              body: r.body,
              createdAt: r.createdAt.toUtc(),
            ),
        ],
      );
}
