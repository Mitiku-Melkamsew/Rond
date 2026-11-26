import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/widgets/info_banner.dart';
import '../blocs/sync_status_bloc.dart';
import '../blocs/sync_status_state.dart';

/// Rebuilds when the phone goes online or offline. Writes are online only (SHF-5).
class OnlineBuilder extends StatelessWidget {
  const OnlineBuilder({super.key, required this.builder});
  final Widget Function(BuildContext context, bool online) builder;

  @override
  Widget build(BuildContext context) => BlocBuilder<SyncStatusBloc, SyncStatus>(
    buildWhen: (a, b) => a.isOnline != b.isOnline,
    builder: (context, s) => builder(context, s.isOnline),
  );
}

/// Banner shown on editing screens while offline.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) => OnlineBuilder(
    builder: (_, online) => online
        ? const SizedBox.shrink()
        : const InfoBanner('You are offline. ${AppStrings.connectToEdit}.'),
  );
}

/// Call before a write. Shows "Connect to edit" and returns false when offline.
bool ensureOnline(BuildContext context) {
  if (context.read<SyncStatusBloc>().state.isOnline) return true;
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(const SnackBar(content: Text(AppStrings.connectToEdit)));
  return false;
}
