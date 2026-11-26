import 'package:equatable/equatable.dart';

import '../../../members/domain/entities/app_user.dart';
import '../../../members/domain/entities/membership.dart';
import '../../../places/domain/entities/place.dart';
import '../../../places/domain/entities/slot.dart';
import 'shift.dart';

class ScheduleData extends Equatable {
  const ScheduleData(this.place, this.slots, this.shifts, this.users);

  final Place place;
  final List<Slot> slots;
  final List<Shift> shifts; // this place only
  final List<AppUser> users;

  @override
  List<Object?> get props => [place, slots, shifts, users];
}

class EditShiftData extends Equatable {
  const EditShiftData(
    this.shift,
    this.allShifts,
    this.users,
    this.placeNames,
    this.memberships,
  );

  final Shift? shift;
  final List<Shift> allShifts; // all places, for double-booking checks (SHF-9)
  final List<AppUser> users;
  final Map<String, String> placeNames;
  final List<Membership> memberships;

  @override
  List<Object?> get props => [shift, allShifts, users, placeNames, memberships];
}

class OtherGuard extends Equatable {
  const OtherGuard(this.user, this.homePlace);

  final AppUser user;
  final String homePlace;

  @override
  List<Object?> get props => [user, homePlace];
}

class GuardPickerData extends Equatable {
  const GuardPickerData(this.members, this.others);

  final List<AppUser> members;
  final List<OtherGuard> others;

  @override
  List<Object?> get props => [members, others];
}
