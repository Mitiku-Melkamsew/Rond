import '../../../../core/data/app_database.dart';
import '../../../../core/data/error_mapper.dart';
import '../../../../core/result/result.dart';
import '../../../../core/util/combine_latest.dart';
import '../../domain/entities/current_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_datasource.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(
    this._remote,
    this._local, {
    Future<void> Function()? onSignOut,
  }) : _onSignOut = onSignOut;

  final AuthRemoteDataSource _remote;
  final AuthLocalDataSource _local;
  final Future<void> Function()? _onSignOut;

  @override
  Future<Result<void>> signIn({
    required String phone,
    required String password,
  }) async {
    try {
      await _remote.signIn(phone: phone, password: password);
      return const Ok<void>(null);
    } catch (e) {
      return Err<void>(mapError(e));
    }
  }

  @override
  Future<Result<void>> changePassword(String newPassword) async {
    try {
      await _remote.updatePassword(newPassword);
      return const Ok<void>(null);
    } catch (e) {
      return Err<void>(mapError(e));
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _remote.signOutLocal();
    } catch (_) {}
    try {
      await _onSignOut?.call();
    } catch (_) {}
    await _local.clearSnapshot(); // AUTH-6
  }

  /// "Who am I" comes from the local snapshot, so the app opens offline (AUTH-2).
  @override
  Stream<CurrentUser?> watchCurrentUser() =>
      combineLatest<SyncStateRow?>([
        _local.watchSyncState(),
        _remote.watchHasSession(),
      ], (v) => v[0] as SyncStateRow?).asyncMap((state) async {
        if (!_remote.hasSession) return null;
        final id = state?.currentUserId;
        if (id == null) return null;
        return _local.loadActiveUser(id);
      });
}
