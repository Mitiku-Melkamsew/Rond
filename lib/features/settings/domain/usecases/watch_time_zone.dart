import '../repositories/settings_repository.dart';

class WatchTimeZone {
  WatchTimeZone(this._repo);
  final SettingsRepository _repo;

  Stream<String> call() => _repo.watchTimeZone();
}
