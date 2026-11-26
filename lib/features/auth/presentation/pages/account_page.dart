import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/prompt_dialog.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../../../sync/presentation/widgets/sync_chip.dart';
import '../blocs/account_bloc.dart';
import '../blocs/account_event.dart';
import '../blocs/account_state.dart';
import '../blocs/auth_bloc.dart';
import '../blocs/auth_event.dart';

/// Account: details, alarm settings (ALM-1, ALM-4), change password (AUTH-4), log out (AUTH-6).
class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<AccountBloc>()..add(const AccountStarted()),
    child: const _AccountView(),
  );
}

class _AccountView extends StatelessWidget {
  const _AccountView();

  @override
  Widget build(BuildContext context) => BlocConsumer<AccountBloc, AccountState>(
    listener: (context, s) {
      final msg = s.feedback;
      if (msg != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: s.isError ? context.colors.danger : null,
          ),
        );
        context.read<AccountBloc>().add(const AccountFeedbackCleared());
      }
    },
    builder: (context, s) {
      if (s.loading) {
        return const AppPage(
          title: 'Account',
          actions: [SyncChip(), SizedBox(width: 12)],
          children: [SkeletonList()],
        );
      }
      final data = s.data;
      if (data == null) return const AppPage(title: 'Account', children: []);
      final alarm = data.alarm;
      final lead = [5, 10, 15, 30, 45, 60].contains(alarm.leadMinutes)
          ? alarm.leadMinutes
          : 10;
      return AppPage(
        title: 'Account',
        actions: const [SyncChip(), SizedBox(width: 12)],
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(data.user.displayName, style: context.text.titleLarge),
                Text(
                  data.user.phone,
                  style: context.text.bodyMedium?.copyWith(
                    color: context.colors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SectionLabel('Alarms'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Alarms on'),
                  value: alarm.enabled,
                  onChanged: (v) =>
                      context.read<AccountBloc>().add(AccountAlarmsToggled(v)),
                ),
                ListTile(
                  title: const Text('Ring before my shift'),
                  trailing: DropdownButton<int>(
                    value: lead,
                    items: [
                      for (final m in [5, 10, 15, 30, 45, 60])
                        DropdownMenuItem(value: m, child: Text('$m min')),
                    ],
                    onChanged: (m) {
                      if (m != null) {
                        context.read<AccountBloc>().add(
                          AccountLeadMinutesChanged(m),
                        );
                      }
                    },
                  ),
                ),
                ListTile(
                  title: const Text('Alarm setup guide'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/alarm-guide'),
                ),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: s.busy ? null : () => _changePassword(context),
            child: const Text('Change password'),
          ),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: context.colors.danger,
              side: BorderSide(color: context.colors.danger),
            ),
            onPressed: () => _logout(context),
            child: const Text('Log out'),
          ),
        ],
      );
    },
  );

  Future<void> _logout(BuildContext context) async {
    final ok = await confirmDialog(
      context,
      title: 'Log out?',
      message: 'You need a connection to log in again.',
      confirmLabel: 'Log out',
      danger: true,
    );
    if (ok && context.mounted) {
      context.read<AuthBloc>().add(const AuthLogoutRequested());
    }
  }

  Future<void> _changePassword(BuildContext context) async {
    if (!ensureOnline(context)) return;
    final pw = await promptDialog(
      context,
      title: 'Change password',
      label: 'New password',
      obscure: true,
    );
    if (pw != null && context.mounted) {
      context.read<AccountBloc>().add(AccountPasswordSubmitted(pw));
    }
  }
}
