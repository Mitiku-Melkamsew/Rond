import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../domain/repositories/alarm_permissions.dart';
import '../blocs/alarm_guide_bloc.dart';
import '../blocs/alarm_guide_event.dart';
import '../blocs/alarm_guide_state.dart';

/// Alarms only ring if Android allows them. Requests permissions and guides battery settings (ALM-2).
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
    builder: (context, s) => AppPage(
      title: 'Make alarms reliable',
      bottom: FilledButton(
        onPressed: () => context.read<AlarmGuideBloc>().add(
          const AlarmGuideTestAlarmScheduled(),
        ),
        child: const Text('Test alarm in 1 minute'),
      ),
      children: [
        Text(
          'Alarms ring only if Android allows them. Allow each permission below, then tap Test alarm.',
          style: context.text.bodyLarge?.copyWith(color: context.colors.muted),
        ),
        _Step(
          title: 'Allow exact alarms',
          text: 'Lets Rond ring at the exact shift reminder time.',
          granted: s.status.exactAlarm,
          actionLabel: 'Allow',
          onPressed: () => context.read<AlarmGuideBloc>().add(
            const AlarmGuideExactAlarmRequested(),
          ),
        ),
        _Step(
          title: 'Allow notifications',
          text: 'Shows the shift and place on the alarm alert.',
          granted: s.status.notifications,
          actionLabel: 'Allow',
          onPressed: () => context.read<AlarmGuideBloc>().add(
            const AlarmGuideNotificationsRequested(),
          ),
        ),
        _Step(
          title: 'Battery: Unrestricted',
          text:
              'Stops the phone from closing Rond when cleared or after reboot. On Xiaomi, Tecno, Infinix, or Oppo phones, also turn on Auto-start in phone Settings.',
          granted: s.status.batteryUnrestricted,
          actionLabel: 'Open settings',
          onPressed: () => context.read<AlarmGuideBloc>().add(
            const AlarmGuideBatterySettingsRequested(),
          ),
        ),
      ],
    ),
  );
}

class _Step extends StatelessWidget {
  const _Step({
    required this.title,
    required this.text,
    required this.granted,
    required this.actionLabel,
    required this.onPressed,
  });

  final String title;
  final String text;
  final bool? granted;
  final String actionLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: context.text.titleMedium)),
            if (granted == true)
              const StatusChip('Allowed', tone: Tone.success)
            else if (granted == false)
              const StatusChip('Needed', tone: Tone.warning),
          ],
        ),
        Text(
          text,
          style: context.text.bodyMedium?.copyWith(color: context.colors.muted),
        ),
        Gap.md,
        OutlinedButton(onPressed: onPressed, child: Text(actionLabel)),
      ],
    ),
  );
}
