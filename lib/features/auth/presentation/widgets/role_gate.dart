import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/injection.dart';
import '../../domain/entities/current_user.dart';
import '../../domain/entities/permissions.dart';
import '../blocs/auth_bloc.dart';
import '../blocs/auth_state.dart';

/// Declarative capability check fed by [AuthBloc] and [Permissions].
/// Replaces inline role checks scattered through leaf widgets.
class RoleGate extends StatelessWidget {
  const RoleGate({
    super.key,
    required this.allowed,
    required this.child,
    this.fallback = const SizedBox.shrink(),
  });

  final bool Function(Permissions permissions, CurrentUser user) allowed;
  final Widget child;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    if (auth is! Authenticated) return fallback;
    final perms = sl<Permissions>();
    return allowed(perms, auth.user) ? child : fallback;
  }
}
