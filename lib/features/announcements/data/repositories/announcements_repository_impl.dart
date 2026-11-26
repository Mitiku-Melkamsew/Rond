import '../../../../core/data/write_helpers.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/announcement.dart';
import '../../domain/repositories/announcements_repository.dart';
import '../datasources/announcements_local_datasource.dart';
import '../datasources/announcements_remote_datasource.dart';

class AnnouncementsRepositoryImpl implements AnnouncementsRepository {
  AnnouncementsRepositoryImpl(this._local, this._remote);
  final AnnouncementsLocalDataSource _local;
  final AnnouncementsRemoteDataSource _remote;

  @override
  Stream<List<Announcement>> watchAnnouncements() =>
      _local.watchAnnouncements();

  @override
  Future<Result<void>> create({
    String? placeId,
    required String title,
    required String body,
    required String createdBy,
  }) => guardedWrite(
    () => _remote.create(
      placeId: placeId,
      title: title,
      body: body,
      createdBy: createdBy,
    ),
  );

  @override
  Future<Result<void>> update({
    required String id,
    required String title,
    required String body,
  }) => guardedWrite(
    () => _remote.update(id: id, title: title, body: body),
    expectRows: true,
  );

  @override
  Future<Result<void>> delete(String id) =>
      guardedWrite(() => _remote.delete(id), expectRows: true);
}
