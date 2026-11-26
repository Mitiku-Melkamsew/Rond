import 'package:equatable/equatable.dart';

import '../../domain/entities/app_user.dart';

class AddMemberState extends Equatable {
  const AddMemberState({
    this.loading = true,
    this.placeId = '',
    this.users = const [],
    this.selectedIds = const {},
    this.query = '',
    this.asGuard = true,
    this.asCoordinator = false,
    this.busy = false,
    this.error,
    this.done = false,
  });

  final bool loading;
  final String placeId;
  final List<AppUser> users;
  final Set<String> selectedIds;
  final String query;
  final bool asGuard;
  final bool asCoordinator;
  final bool busy;
  final String? error;
  final bool done;

  List<AppUser> get filteredUsers {
    final q = query.toLowerCase();
    return [
      for (final u in users)
        if (u.displayName.toLowerCase().contains(q) || u.phone.contains(query))
          u,
    ];
  }

  AddMemberState copyWith({
    bool? loading,
    String? placeId,
    List<AppUser>? users,
    Set<String>? selectedIds,
    String? query,
    bool? asGuard,
    bool? asCoordinator,
    bool? busy,
    String? error,
    bool clearError = false,
    bool? done,
  }) => AddMemberState(
    loading: loading ?? this.loading,
    placeId: placeId ?? this.placeId,
    users: users ?? this.users,
    selectedIds: selectedIds ?? this.selectedIds,
    query: query ?? this.query,
    asGuard: asGuard ?? this.asGuard,
    asCoordinator: asCoordinator ?? this.asCoordinator,
    busy: busy ?? this.busy,
    error: clearError ? null : (error ?? this.error),
    done: done ?? this.done,
  );

  @override
  List<Object?> get props => [
    loading,
    placeId,
    users,
    selectedIds,
    query,
    asGuard,
    asCoordinator,
    busy,
    error,
    done,
  ];
}
