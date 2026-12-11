import 'package:equatable/equatable.dart';

import '../../domain/entities/member_item.dart';
import '../../domain/entities/membership.dart';

sealed class MembersEvent extends Equatable {
  const MembersEvent();
  @override
  List<Object?> get props => [];
}

class MembersStarted extends MembersEvent {
  const MembersStarted(this.placeId);
  final String placeId;
  @override
  List<Object?> get props => [placeId];
}

class MemberMoved extends MembersEvent {
  const MemberMoved({required this.membershipId, required this.delta});
  final String membershipId;
  final int delta;
  @override
  List<Object?> get props => [membershipId, delta];
}

class MemberFixedSlotChanged extends MembersEvent {
  const MemberFixedSlotChanged({required this.membership, this.slotId});
  final Membership membership;
  final String? slotId;
  @override
  List<Object?> get props => [membership, slotId];
}

class MemberGuardToggled extends MembersEvent {
  const MemberGuardToggled(this.membership);
  final Membership membership;
  @override
  List<Object?> get props => [membership];
}

class MemberCoordinatorToggled extends MembersEvent {
  const MemberCoordinatorToggled(this.membership);
  final Membership membership;
  @override
  List<Object?> get props => [membership];
}

class MemberRemovalRequested extends MembersEvent {
  const MemberRemovalRequested(this.item);
  final MemberItem item;
  @override
  List<Object?> get props => [item];
}

class MemberRemovalConfirmed extends MembersEvent {
  const MemberRemovalConfirmed({
    required this.item,
    required this.upcomingShifts,
  });
  final MemberItem item;
  final int upcomingShifts;
  @override
  List<Object?> get props => [item, upcomingShifts];
}

class MembersFeedbackCleared extends MembersEvent {
  const MembersFeedbackCleared();
}

class MemberAvailabilityChanged extends MembersEvent {
  const MemberAvailabilityChanged({
    required this.userId,
    this.until,
    this.reason,
  });

  final String userId;
  final DateTime? until;
  final String? reason;

  @override
  List<Object?> get props => [userId, until, reason];
}
