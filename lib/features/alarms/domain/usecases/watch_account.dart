import '../../../../core/util/combine_latest.dart';
import '../../../auth/domain/entities/current_user.dart';
import '../../../auth/domain/repositories/auth_repository.dart';
import '../entities/account_data.dart';
import '../entities/alarm_settings_data.dart';
import '../repositories/alarm_settings_repository.dart';

class WatchAccount {
  WatchAccount(this._auth, this._settings);
  final AuthRepository _auth;
  final AlarmSettingsRepository _settings;

  Stream<AccountData?> call() => combineLatest<AccountData?>(
    [_auth.watchCurrentUser(), _settings.watch()],
    (v) => v[0] == null
        ? null
        : AccountData(v[0] as CurrentUser, v[1] as AlarmSettingsData),
  );
}
