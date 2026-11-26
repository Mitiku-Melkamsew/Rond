import '../../../../core/result/result.dart';

abstract interface class SettingsRepository {
  Stream<String> watchTimeZone();
  Future<Result<void>> setTimeZone(String zoneName);
}
