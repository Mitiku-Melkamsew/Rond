import 'package:equatable/equatable.dart';

import '../../domain/entities/user_admin_item.dart';

enum UserFilter { all, active, unavailable }

sealed class AdminUsersEvent extends Equatable {
  const AdminUsersEvent();
  @override
  List<Object?> get props => [];
}

class AdminUsersStarted extends AdminUsersEvent {
  const AdminUsersStarted();
}

class AdminUsersQueryChanged extends AdminUsersEvent {
  const AdminUsersQueryChanged(this.query);
  final String query;
  @override
  List<Object?> get props => [query];
}

class AdminUsersFilterChanged extends AdminUsersEvent {
  const AdminUsersFilterChanged(this.filter);
  final UserFilter filter;
  @override
  List<Object?> get props => [filter];
}

class AdminUserPasswordReset extends AdminUsersEvent {
  const AdminUserPasswordReset({required this.userId, required this.password});
  final String userId;
  final String password;
  @override
  List<Object?> get props => [userId, password];
}

class AdminUserActiveUpdated extends AdminUsersEvent {
  const AdminUserActiveUpdated({required this.item, required this.active});
  final UserAdminItem item;
  final bool active;
  @override
  List<Object?> get props => [item, active];
}

class AdminUsersFeedbackCleared extends AdminUsersEvent {
  const AdminUsersFeedbackCleared();
}
