import 'package:equatable/equatable.dart';

import '../../../places/domain/entities/slot.dart';
import 'app_user.dart';
import 'membership.dart';

class MemberItem extends Equatable {
  const MemberItem(this.membership, this.user, this.fixedSlot);

  final Membership membership;
  final AppUser user;
  final Slot? fixedSlot;

  @override
  List<Object?> get props => [membership, user, fixedSlot];
}

class MembersData extends Equatable {
  const MembersData(this.items, this.slots);

  final List<MemberItem> items;
  final List<Slot> slots;

  @override
  List<Object?> get props => [items, slots];
}
