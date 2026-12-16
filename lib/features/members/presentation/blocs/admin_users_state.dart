import 'package:equatable/equatable.dart';

import '../../../schedule/domain/entities/affected_guard.dart';
import '../../domain/entities/user_admin_item.dart';
import 'admin_users_event.dart';

class AdminUsersState extends Equatable {
  const AdminUsersState({
    this.loading = true,
    this.items = const [],
    this.query = '',
    this.filter = UserFilter.all,
    this.feedback,
    this.isError = false,
    this.affectedRows,
  });

  final bool loading;
  final List<UserAdminItem> items;
  final String query;
  final UserFilter filter;
  final String? feedback;
  final bool isError;
  final List<AffectedRow>? affectedRows;

  List<UserAdminItem> get filteredItems {
    final q = query.toLowerCase();
    final now = DateTime.now().toUtc();
    return [
      for (final i in items)
        if ((filter == UserFilter.all ||
                (filter == UserFilter.active && i.user.isActive) ||
                (filter == UserFilter.unavailable &&
                    i.user.isActive &&
                    i.user.isUnavailableAt(now)) ||
                (filter == UserFilter.inactive && !i.user.isActive)) &&
            (i.user.displayName.toLowerCase().contains(q) ||
                i.user.phone.contains(query)))
          i,
    ];
  }

  /// Users grouped by place for the admin list. A user in two places appears
  /// under both; users with no place come last under "No place".
  List<UserGroup> get groups {
    final byPlace = <String, List<UserAdminItem>>{};
    final noPlace = <UserAdminItem>[];
    for (final i in filteredItems) {
      if (i.placeNames.isEmpty) {
        noPlace.add(i);
        continue;
      }
      for (final name in i.placeNames) {
        (byPlace[name] ??= []).add(i);
      }
    }
    final names = byPlace.keys.toList()..sort();
    return [
      for (final n in names) UserGroup(n, byPlace[n]!),
      if (noPlace.isNotEmpty) UserGroup('No place', noPlace),
    ];
  }

  AdminUsersState copyWith({
    bool? loading,
    List<UserAdminItem>? items,
    String? query,
    UserFilter? filter,
    String? feedback,
    bool clearFeedback = false,
    bool? isError,
    List<AffectedRow>? affectedRows,
    bool clearAffectedRows = false,
  }) => AdminUsersState(
    loading: loading ?? this.loading,
    items: items ?? this.items,
    query: query ?? this.query,
    filter: filter ?? this.filter,
    feedback: clearFeedback ? null : (feedback ?? this.feedback),
    isError: isError ?? this.isError,
    affectedRows: clearAffectedRows
        ? null
        : (affectedRows ?? this.affectedRows),
  );

  @override
  List<Object?> get props => [
    loading,
    items,
    query,
    filter,
    feedback,
    isError,
    affectedRows,
  ];
}

class UserGroup extends Equatable {
  const UserGroup(this.title, this.items);

  final String title;
  final List<UserAdminItem> items;

  @override
  List<Object?> get props => [title, items];
}
