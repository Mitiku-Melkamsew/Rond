import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme_preference.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_tile.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/guard_avatar.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../../core/widgets/status_icon_circle.dart';
import '../blocs/account_bloc.dart';
import '../blocs/account_event.dart';
import '../blocs/account_state.dart';
import '../blocs/auth_bloc.dart';
import '../blocs/auth_event.dart';

/// Account hub linking to Profile, Alarm, Display, Change password, and Log out.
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

  String _displaySummary(
    AppThemePreference mode,
    bool ethClock,
    bool ethCalendar,
  ) {
    final clockText = (ethClock && ethCalendar)
        ? 'Ethiopian clock and calendar'
        : ethClock
        ? 'Ethiopian clock'
        : ethCalendar
        ? 'Ethiopian calendar'
        : 'Standard clock and calendar';
    return '${mode.label} · $clockText';
  }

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
        return const AppPage(title: 'Account', children: [SkeletonList()]);
      }
      final data = s.data;
      if (data == null) return const AppPage(title: 'Account', children: []);
      final alarm = data.alarm;
      final c = context.colors;

      final String alarmSub;
      final Tone? alarmSubTone;
      if (!alarm.enabled) {
        alarmSub = 'Alarms are off';
        alarmSubTone = Tone.warning;
      } else if (s.alarmSetupIncomplete) {
        final count = s.missingChecks > 0 ? s.missingChecks : 1;
        alarmSub =
            '$count ${count == 1 ? 'step' : 'steps'} left to make alarms ring';
        alarmSubTone = Tone.warning;
      } else {
        alarmSub = '${alarm.leadMinutes} min before · All set';
        alarmSubTone = null;
      }

      return AppPage(
        title: 'Account',
        children: [
          AppCard(
            padding: EdgeInsets.zero,
            child: AppTile(
              leading: GuardAvatar(name: data.user.displayName, size: 48),
              title: data.user.displayName,
              subtitle: data.user.phone,
              showChevron: true,
              onTap: () => context.push('/account/profile'),
            ),
          ),
          AppCard(
            padding: EdgeInsets.zero,
            child: AppTile(
              leading: StatusIconCircle(
                icon: Icons.alarm_outlined,
                tone: alarm.enabled ? Tone.primary : Tone.neutral,
              ),
              title: 'Alarm',
              subtitle: alarmSub,
              subtitleTone: alarmSubTone,
              trailing: Switch(
                value: alarm.enabled,
                onChanged: (v) =>
                    context.read<AccountBloc>().add(AccountAlarmsToggled(v)),
              ),
              onTap: () async {
                final bloc = context.read<AccountBloc>();
                await context.push('/alarm-guide');
                if (context.mounted) {
                  bloc.add(const AccountAlarmReadinessChecked());
                }
              },
            ),
          ),
          AppCard(
            padding: EdgeInsets.zero,
            child: AppTile(
              leading: const StatusIconCircle(
                icon: Icons.tune_rounded,
                tone: Tone.primary,
              ),
              title: 'Display',
              subtitle: _displaySummary(
                alarm.themeMode,
                alarm.useEthiopianClock,
                alarm.useEthiopianCalendar,
              ),
              showChevron: true,
              onTap: () => context.push('/account/display'),
            ),
          ),
          AppCard(
            padding: EdgeInsets.zero,
            child: AppTile(
              leading: const StatusIconCircle(
                icon: Icons.lock_outline_rounded,
                tone: Tone.primary,
              ),
              title: 'Change password',
              subtitle: 'Keep your account safe',
              showChevron: true,
              onTap: () => context.push('/account/password'),
            ),
          ),
          AppCard(
            color: c.surface,
            onTap: () => _logout(context),
            child: Center(
              child: Text(
                'Log out',
                style: context.text.titleMedium?.copyWith(color: c.danger),
              ),
            ),
          ),
        ],
      );
    },
  );

  Future<void> _logout(BuildContext context) async {
    final c = context.colors;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      builder: (ctx) => AppSheet(
        title: 'Log out of Rond?',
        subtitle: 'Your shift alarms will stop until you sign in again.',
        children: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: c.danger,
              foregroundColor: onColor(c.danger),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log out'),
          ),
          Gap.sm,
          FilledButton.tonal(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(AppSizes.minTap),
              backgroundColor: c.surfaceSubtle,
              foregroundColor: context.scheme.onSurface,
            ),
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Stay signed in'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      context.read<AuthBloc>().add(const AuthLogoutRequested());
    }
  }
}
