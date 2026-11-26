import '../../../../core/result/result.dart';
import '../entities/announcement.dart';

abstract interface class AnnouncementsRepository {
  Stream<List<Announcement>> watchAnnouncements();
  Future<Result<void>> create({
    String? placeId,
    required String title,
    required String body,
    required String createdBy,
  });
  Future<Result<void>> update({
    required String id,
    required String title,
    required String body,
  });
  Future<Result<void>> delete(String id);
}
