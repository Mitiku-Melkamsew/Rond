import '../../../../core/text/name_casing.dart';
import '../../../../core/util/combine_latest.dart';
import '../../../members/domain/entities/app_user.dart';
import '../../../members/domain/entities/membership.dart';
import '../../../members/domain/repositories/members_repository.dart';
import '../../../places/domain/entities/place.dart';
import '../../../places/domain/entities/slot.dart';
import '../../../places/domain/repositories/places_repository.dart';
import '../entities/shift.dart';
import '../repositories/schedule_repository.dart';

class NightEditorData {
  const NightEditorData({
    required this.place,
    required this.slots,
    required this.placeShifts,
    required this.allShifts,
    required this.activeGuards,
    required this.otherGuards,
    required this.homePlaceByUser,
    required this.allUsers,
    required this.placeNames,
  });

  final Place place;
  final List<Slot> slots;
  final List<Shift> placeShifts;
  final List<Shift> allShifts;
  final List<AppUser> activeGuards;
  final List<AppUser> otherGuards;
  final Map<String, String> homePlaceByUser;
  final List<AppUser> allUsers;
  final Map<String, String> placeNames;
}

class WatchNightEditorData {
  WatchNightEditorData(this._places, this._members, this._schedule);

  final PlacesRepository _places;
  final MembersRepository _members;
  final ScheduleRepository _schedule;

  Stream<NightEditorData?> call(String placeId) =>
      combineLatest<NightEditorData?>(
        [
          _places.watchPlaces(),
          _places.watchSlots(placeId),
          _schedule.watchShifts(),
          _members.watchUsers(),
          _members.watchMemberships(),
        ],
        (v) {
          final places = v[0] as List<Place>;
          final place = places.where((p) => p.id == placeId).firstOrNull;
          if (place == null) return null;
          final slots = v[1] as List<Slot>;
          final allShifts = v[2] as List<Shift>;
          final users = v[3] as List<AppUser>;
          final memberships = v[4] as List<Membership>;
          final userById = {for (final u in users) u.id: u};
          final placeGuardIds = {
            for (final m in memberships)
              if (m.placeId == placeId && m.isGuard) m.userId,
          };
          final otherGuardIds = {
            for (final m in memberships)
              if (m.placeId != placeId && m.isGuard) m.userId,
          }..removeAll(placeGuardIds);
          final activeGuards = [
            for (final id in placeGuardIds)
              if (userById[id]?.isActive ?? false) userById[id]!,
          ]..sort((a, b) => a.displayName.compareTo(b.displayName));
          final placeNames = {
            for (final p in places) p.id: NameCasing.titleCase(p.name),
          };
          final homePlaceByUser = <String, String>{};
          for (final m in memberships) {
            if (m.placeId != placeId &&
                m.isGuard &&
                !placeGuardIds.contains(m.userId)) {
              homePlaceByUser.putIfAbsent(
                m.userId,
                () => placeNames[m.placeId] ?? '',
              );
            }
          }
          final otherGuards = [
            for (final u in users)
              if (u.isActive && otherGuardIds.contains(u.id)) u,
          ]..sort((a, b) => a.displayName.compareTo(b.displayName));

          return NightEditorData(
            place: place,
            slots: slots,
            placeShifts: [
              for (final s in allShifts)
                if (s.placeId == placeId) s,
            ],
            allShifts: allShifts,
            activeGuards: activeGuards,
            otherGuards: otherGuards,
            homePlaceByUser: homePlaceByUser,
            allUsers: [
              for (final u in users)
                if (u.isActive) u,
            ]..sort((a, b) => a.displayName.compareTo(b.displayName)),
            placeNames: placeNames,
          );
        },
      );
}
