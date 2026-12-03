import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_tile.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/grouped_card.dart';
import '../../../../core/widgets/status_icon_circle.dart';
import '../../domain/repositories/alarm_permissions.dart';
import '../blocs/alarm_guide_bloc.dart';
import '../blocs/alarm_guide_event.dart';
import '../blocs/alarm_guide_state.dart';

/// Alarms setup guide: shows only the steps required and not yet granted on
/// this phone; displays "All setup done" once everything needed is ready (ALM-2).
class AlarmGuidePage extends StatelessWidget {
  const AlarmGuidePage({super.key, this.permissions});
  final AlarmPermissions? permissions;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) {
      final p = permissions;
      final bloc = p == null ? sl<AlarmGuideBloc>() : AlarmGuideBloc(p, sl());
      return bloc..add(const AlarmGuideRefreshed());
    },
    child: const _AlarmGuideView(),
  );
}

class _AlarmGuideView extends StatefulWidget {
  const _AlarmGuideView();

  @override
  State<_AlarmGuideView> createState() => _AlarmGuideViewState();
}

class _AlarmGuideViewState extends State<_AlarmGuideView>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<AlarmGuideBloc>().add(const AlarmGuideRefreshed());
    }
  }

  (String label, VoidCallback action) _primaryAction(
    BuildContext context,
    AlarmGuideState s,
  ) {
    final bloc = context.read<AlarmGuideBloc>();
    if (s.status.needsExactAlarm) {
      return (
        'Allow exact alarms',
        () => bloc.add(const AlarmGuideExactAlarmRequested()),
      );
    }
    if (s.status.needsNotifications) {
      return (
        'Allow notifications',
        () => bloc.add(const AlarmGuideNotificationsRequested()),
      );
    }
    if (s.status.needsBattery) {
      return (
        'Fix battery setting',
        () => bloc.add(const AlarmGuideBatterySettingsRequested()),
      );
    }
    if (s.status.needsAutostart) {
      return ('Allow Autostart', () => _showAutostartSheet(context));
    }
    return ('Done', () => context.pop());
  }

  void _showAutostartSheet(BuildContext context) {
    final bloc = context.read<AlarmGuideBloc>();
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => AppSheet(
        title: 'Autostart on your phone',
        subtitle:
            'Tecno, Infinix, Xiaomi, and Oppo phones block cleared-app alarms unless Autostart is allowed.',
        children: [
          Text(
            '1. Tap Open app settings below.\n'
            '2. Turn on Autostart / Background launch.\n'
            '3. Set Battery to Unrestricted.',
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.muted,
              height: 1.5,
            ),
          ),
          Gap.lg,
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              bloc.add(const AlarmGuideBatterySettingsRequested());
            },
            child: const Text('Open app settings'),
          ),
          Gap.xs,
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              bloc.add(const AlarmGuideAutostartConfirmed());
            },
            child: const Text('I turned it on'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<AlarmGuideBloc, AlarmGuideState>(
    listener: (context, s) {
      final msg = s.feedback;
      if (msg != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(msg)));
        context.read<AlarmGuideBloc>().add(const AlarmGuideFeedbackCleared());
      }
    },
    builder: (context, s) {
      final bloc = context.read<AlarmGuideBloc>();
      final (primaryLabel, onPrimary) = _primaryAction(context, s);

      final requiredSteps = <Widget>[
        if (s.status.needsExactAlarm)
          AppTile(
            leading: const StatusIconCircle(
              icon: Icons.warning_amber_rounded,
              tone: Tone.warning,
            ),
            title: 'Exact alarms',
            subtitle: 'Ring at the exact time',
            showChevron: true,
            onTap: () => bloc.add(const AlarmGuideExactAlarmRequested()),
          ),
        if (s.status.needsNotifications)
          AppTile(
            leading: const StatusIconCircle(
              icon: Icons.warning_amber_rounded,
              tone: Tone.warning,
            ),
            title: 'Notifications',
            subtitle: 'Show the shift on the lock screen',
            showChevron: true,
            onTap: () => bloc.add(const AlarmGuideNotificationsRequested()),
          ),
        if (s.status.needsBattery)
          AppTile(
            leading: const StatusIconCircle(
              icon: Icons.warning_amber_rounded,
              tone: Tone.warning,
            ),
            title: 'Battery',
            subtitle: 'Runs in the background',
            showChevron: true,
            onTap: () => bloc.add(const AlarmGuideBatterySettingsRequested()),
          ),
        if (s.status.needsAutostart)
          AppTile(
            leading: const StatusIconCircle(
              icon: Icons.warning_amber_rounded,
              tone: Tone.warning,
            ),
            title: 'Autostart',
            subtitle: 'Required on this phone',
            showChevron: true,
            onTap: () => _showAutostartSheet(context),
          ),
      ];

      final allDone = requiredSteps.isEmpty;

      return AppPage(
        title: 'Alarms',
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton(onPressed: onPrimary, child: Text(primaryLabel)),
            Gap.xs,
            TextButton(
              onPressed: () => bloc.add(const AlarmGuideTestAlarmScheduled()),
              child: const Text('Send a test alarm'),
            ),
          ],
        ),
        children: [
          if (allDone)
            AppCard(
              child: Row(
                children: [
                  const StatusIconCircle(
                    icon: Icons.check_circle_outline,
                    tone: Tone.success,
                  ),
                  Gap.md,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'All setup done',
                          style: context.text.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Alarms are ready on this phone.',
                          style: context.text.bodyMedium?.copyWith(
                            color: context.colors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else ...[
            Text(
              'Turn these on so alarms keep ringing even after you clear the app.',
              style: context.text.bodyLarge?.copyWith(
                color: context.colors.muted,
              ),
            ),
            GroupedCard(children: requiredSteps),
          ],
          Text(
            'Never use Force stop. It cancels every alarm.',
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.muted,
            ),
          ),
        ],
      );
    },
  );
}
