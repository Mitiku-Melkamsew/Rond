import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_tile.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/grouped_card.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/status_icon_circle.dart';
import '../../domain/repositories/alarm_permissions.dart';
import '../blocs/alarm_guide_bloc.dart';
import '../blocs/alarm_guide_event.dart';
import '../blocs/alarm_guide_state.dart';

/// Alarms setup checklist matching the clean 4-row card design (ALM-2).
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
    if (s.status.exactAlarm == false) {
      return (
        'Allow exact alarms',
        () => bloc.add(const AlarmGuideExactAlarmRequested()),
      );
    }
    if (s.status.notifications == false) {
      return (
        'Allow notifications',
        () => bloc.add(const AlarmGuideNotificationsRequested()),
      );
    }
    if (s.status.batteryUnrestricted != true) {
      return (
        'Fix battery setting',
        () => bloc.add(const AlarmGuideBatterySettingsRequested()),
      );
    }
    return (
      'Send a test alarm',
      () => bloc.add(const AlarmGuideTestAlarmScheduled()),
    );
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

      Widget checkBadge(bool? granted) => StatusIconCircle(
        icon: granted == true
            ? Icons.check
            : (granted == false
                  ? Icons.warning_amber_rounded
                  : Icons.help_outline),
        tone: granted == true
            ? Tone.success
            : (granted == false ? Tone.warning : Tone.neutral),
      );

      return AppPage(
        title: 'Alarms',
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton(onPressed: onPrimary, child: Text(primaryLabel)),
            if (primaryLabel != 'Send a test alarm') ...[
              Gap.xs,
              TextButton(
                onPressed: () => bloc.add(const AlarmGuideTestAlarmScheduled()),
                child: const Text('Send a test alarm'),
              ),
            ],
          ],
        ),
        children: [
          if (s.status.isReady)
            const InfoBanner(
              'Alarms are ready on this phone.',
              tone: Tone.success,
              icon: Icons.check_circle_outline,
            )
          else
            Text(
              'Alarms keep ringing after you clear the app, as long as these are on.',
              style: context.text.bodyLarge?.copyWith(
                color: context.colors.muted,
              ),
            ),
          GroupedCard(
            children: [
              AppTile(
                leading: checkBadge(s.status.exactAlarm),
                title: 'Exact alarms',
                subtitle: 'Ring at the exact time',
                showChevron: s.status.exactAlarm != true,
                onTap: () => bloc.add(const AlarmGuideExactAlarmRequested()),
              ),
              AppTile(
                leading: checkBadge(s.status.notifications),
                title: 'Notifications',
                subtitle: 'Show the shift on the lock screen',
                showChevron: s.status.notifications != true,
                onTap: () => bloc.add(const AlarmGuideNotificationsRequested()),
              ),
              AppTile(
                leading: checkBadge(s.status.batteryUnrestricted),
                title: 'Battery',
                subtitle: 'Runs in the background',
                showChevron: s.status.batteryUnrestricted != true,
                onTap: () =>
                    bloc.add(const AlarmGuideBatterySettingsRequested()),
              ),
              AppTile(
                leading: const StatusIconCircle(
                  icon: Icons.info_outline,
                  tone: Tone.neutral,
                ),
                title: 'Autostart',
                subtitle: 'OEM phones (Tecno, Infinix, Xiaomi, Oppo)',
                showChevron: true,
                onTap: () => _showAutostartSheet(context),
              ),
            ],
          ),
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
