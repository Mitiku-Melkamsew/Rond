import '../../../../core/clock/clock.dart';
import '../../../../core/util/combine_latest.dart';
import '../../../schedule/domain/entities/shift.dart';
import '../../../schedule/domain/repositories/schedule_repository.dart';
import '../entities/app_user.dart';
import '../entities/user_admin_item.dart';
import '../repositories/members_repository.dart';

class WatchUserAdminItems {
  WatchUserAdminItems(this._members, this._schedule, this._clock);
  final MembersRepository _members;
  final ScheduleRepository _schedule;
  final Clock _clock;

  Stream<List<UserAdminItem>> call() => combineLatest<List<UserAdminItem>>(
    [_members.watchUsers(), _schedule.watchShifts()],
    (v) {
      final now = _clock.now();
      final shifts = v[1] as List<Shift>;
      return [
        for (final u in v[0] as List<AppUser>)
          UserAdminItem(
            u,
            shifts
                .where((s) => s.end.isAfter(now) && s.guardIds.contains(u.id))
                .length,
          ),
      ];
    },
  );
}
