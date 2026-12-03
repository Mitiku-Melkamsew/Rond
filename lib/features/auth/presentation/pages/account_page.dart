import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme_preference.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_tile.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/grouped_card.dart';
import '../../../../core/widgets/guard_avatar.dart';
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
          actions: [
            SyncChip(),
            SizedBox(width: AppSpacing.md),
          ],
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
        actions: const [
          SyncChip(),
          SizedBox(width: AppSpacing.md),
        ],
        children: [
          AppCard(
            padding: EdgeInsets.zero,
            child: AppTile(
              leading: GuardAvatar(name: data.user.displayName, size: 48),
              title: data.user.displayName,
              subtitle: data.user.phone,
            ),
          ),
          const SectionLabel('Alarms'),
          GroupedCard(
            children: [
              AppTile(
                title: 'Alarms on',
                trailing: Switch(
                  value: alarm.enabled,
                  onChanged: (v) =>
                      context.read<AccountBloc>().add(AccountAlarmsToggled(v)),
                ),
              ),
              AppTile(
                title: 'Ring before my shift',
                trailing: DropdownButton<int>(
                  value: lead,
                  underline: const SizedBox.shrink(),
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
              if (s.alarmSetupIncomplete)
                AppTile(
                  title: 'Finish alarm setup',
                  subtitle: 'Some permissions are still needed on this phone',
                  subtitleTone: Tone.warning,
                  showChevron: true,
                  onTap: () async {
                    final bloc = context.read<AccountBloc>();
                    await context.push('/alarm-guide');
                    if (context.mounted) {
                      bloc.add(const AccountAlarmReadinessChecked());
                    }
                  },
                ),
            ],
          ),
          const SectionLabel('Display'),
          GroupedCard(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Appearance', style: context.text.titleMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'System follows your phone. Dark is easier at night.',
                      style: context.text.bodySmall?.copyWith(
                        color: context.colors.muted,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<AppThemePreference>(
                        segments: const [
                          ButtonSegment(
                            value: AppThemePreference.system,
                            label: Text('System'),
                          ),
                          ButtonSegment(
                            value: AppThemePreference.light,
                            label: Text('Light'),
                          ),
                          ButtonSegment(
                            value: AppThemePreference.dark,
                            label: Text('Dark'),
                          ),
                        ],
                        selected: {alarm.themeMode},
                        showSelectedIcon: false,
                        onSelectionChanged: (v) => context
                            .read<AccountBloc>()
                            .add(AccountThemeModeChanged(v.first)),
                      ),
                    ),
                  ],
                ),
              ),
              AppTile(
                title: 'Ethiopian clock',
                subtitle: 'Show Ethiopian hours (e.g. 9:00 Night for 3:00 AM)',
                trailing: Switch(
                  value: alarm.useEthiopianClock,
                  onChanged: (v) => context.read<AccountBloc>().add(
                    AccountEthiopianClockToggled(v),
                  ),
                ),
              ),
              AppTile(
                title: 'Ethiopian calendar',
                subtitle: 'Show 13-month Ethiopian dates (Meskerem–Pagume)',
                trailing: Switch(
                  value: alarm.useEthiopianCalendar,
                  onChanged: (v) => context.read<AccountBloc>().add(
                    AccountEthiopianCalendarToggled(v),
                  ),
                ),
              ),
            ],
          ),
          const SectionLabel('Security'),
          OutlinedButton(
            onPressed: s.busy ? null : () => _changePassword(context),
            child: const Text('Change password'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: context.colors.danger),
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
