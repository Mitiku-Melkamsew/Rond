import 'package:equatable/equatable.dart';

import '../../domain/entities/app_user.dart';

/// Which candidates Add member lists: users with no place yet, or users who
/// already belong to another place (added with "Move here").
enum AddMemberFilter { noPlace, otherPlace }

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
    this.filter = AddMemberFilter.noPlace,
    this.placedUserIds = const {},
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
  final AddMemberFilter filter;

  /// Users who belong to at least one place.
  final Set<String> placedUserIds;

  List<AppUser> get filteredUsers {
    final q = query.toLowerCase();
    return [
      for (final u in users)
        if (_matchesFilter(u) &&
            (u.displayName.toLowerCase().contains(q) ||
                u.phone.contains(query)))
          u,
    ];
  }

  bool _matchesFilter(AppUser u) {
    final placed = placedUserIds.contains(u.id);
    return filter == AddMemberFilter.otherPlace ? placed : !placed;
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
    AddMemberFilter? filter,
    Set<String>? placedUserIds,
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
    filter: filter ?? this.filter,
    placedUserIds: placedUserIds ?? this.placedUserIds,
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
    filter,
    placedUserIds,
  ];
}
