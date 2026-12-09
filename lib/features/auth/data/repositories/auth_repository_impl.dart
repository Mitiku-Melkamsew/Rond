import '../../../../core/clock/clock.dart';
import '../../../../core/data/app_database.dart';
import '../../../../core/data/error_mapper.dart';
import '../../../../core/result/failure.dart';
import '../../../../core/result/result.dart';
import '../../../../core/text/name_casing.dart';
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
    Clock clock = const SystemClock(),
  }) : _onSignOut = onSignOut,
       _clock = clock;

  final AuthRemoteDataSource _remote;
  final AuthLocalDataSource _local;
  final Future<void> Function()? _onSignOut;
  final Clock _clock;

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
  Future<Result<void>> changePassword(
    String newPassword, {
    String? currentPassword,
  }) async {
    try {
      if (currentPassword != null) {
        final state = await _local.watchSyncState().first;
        final id = state?.currentUserId;
        final me = id == null ? null : await _local.loadActiveUser(id);
        if (me == null) {
          return const Err<void>(UnauthorizedFailure('Not signed in'));
        }
        try {
          await _remote.signIn(phone: me.phone, password: currentPassword);
        } catch (e) {
          final f = mapError(e);
          if (f is UnauthorizedFailure) {
            return const Err<void>(
              ValidationFailure('That password is not right.'),
            );
          }
          return Err<void>(f);
        }
      }
      await _remote.updatePassword(newPassword);
      return const Ok<void>(null);
    } catch (e) {
      return Err<void>(mapError(e));
    }
  }

  @override
  Future<Result<void>> updateProfile({
    required String firstName,
    required String lastName,
    required String phone,
  }) async {
    try {
      final f = NameCasing.normalizeForDb(firstName);
      final l = NameCasing.normalizeForDb(lastName);
      final joined = NameCasing.joinForDb(f, l);
      final digits = phone.replaceAll(RegExp(r'\D'), '');
      await _remote.updateProfile(
        firstName: f,
        lastName: l,
        phone: digits,
      );
      final state = await _local.watchSyncState().first;
      final id = state?.currentUserId;
      if (id != null) {
        await _local.updateLocalUserProfile(
          userId: id,
          firstName: f,
          lastName: l,
          fullName: joined.isNotEmpty ? joined : f,
          phone: digits,
        );
      }
      return const Ok<void>(null);
    } catch (e) {
      return Err<void>(mapError(e));
    }
  }

  @override
  Future<Result<bool>> setMyAvailability({
    DateTime? until,
    String? reason,
  }) async {
    final state = await _local.watchSyncState().first;
    final id = state?.currentUserId;
    if (id == null) {
      return const Err<bool>(UnauthorizedFailure('Not signed in'));
    }
    final now = _clock.now();
    try {
      await _remote.setMyAvailability(until: until, reason: reason);
      await _local.saveLocalAvailability(
        userId: id,
        until: until,
        reason: reason,
        queuePending: false,
        now: now,
      );
      return const Ok<bool>(true);
    } catch (e) {
      final f = mapError(e);
      if (f is OfflineFailure) {
        await _local.saveLocalAvailability(
          userId: id,
          until: until,
          reason: reason,
          queuePending: true,
          now: now,
        );
        return const Ok<bool>(false);
      }
      return Err<bool>(f);
    }
  }

  @override
  Stream<bool> watchSessionEnded() =>
      combineLatest<bool>([
        _local.watchSyncState(),
        _remote.watchHasSession(),
      ], (v) {
        final state = v[0] as SyncStateRow?;
        return !_remote.hasSession && state?.currentUserId != null;
      }).distinct();

  @override
  Future<void> acknowledgeSessionEnded() => _local.clearSnapshot();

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
