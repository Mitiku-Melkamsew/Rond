import 'package:equatable/equatable.dart';

import '../../../schedule/domain/entities/affected_guard.dart';
import '../../domain/entities/member_item.dart';

class MemberRemovePrompt extends Equatable {
  const MemberRemovePrompt({required this.item, required this.upcomingShifts});

  final MemberItem item;
  final int upcomingShifts;

  @override
  List<Object?> get props => [item, upcomingShifts];
}

class MembersState extends Equatable {
  const MembersState({
    this.loading = true,
    this.placeId = '',
    this.data = const MembersData([], []),
    this.error,
    this.removePrompt,
    this.affectedRows,
  });

  final bool loading;
  final String placeId;
  final MembersData data;
  final String? error;
  final MemberRemovePrompt? removePrompt;
  final List<AffectedRow>? affectedRows;

  MembersState copyWith({
    bool? loading,
    String? placeId,
    MembersData? data,
    String? error,
    bool clearError = false,
    MemberRemovePrompt? removePrompt,
    bool clearRemovePrompt = false,
    List<AffectedRow>? affectedRows,
    bool clearAffectedRows = false,
  }) => MembersState(
    loading: loading ?? this.loading,
    placeId: placeId ?? this.placeId,
    data: data ?? this.data,
    error: clearError ? null : (error ?? this.error),
    removePrompt: clearRemovePrompt
        ? null
        : (removePrompt ?? this.removePrompt),
    affectedRows: clearAffectedRows
        ? null
        : (affectedRows ?? this.affectedRows),
  );

  @override
  List<Object?> get props => [
    loading,
    placeId,
    data,
    error,
    removePrompt,
    affectedRows,
  ];
}
