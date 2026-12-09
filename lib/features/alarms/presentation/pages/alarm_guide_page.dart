import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_tile.dart';
import '../../../../core/widgets/gap.dart';
import '../../domain/repositories/alarm_permissions.dart';
import '../blocs/alarm_guide_bloc.dart';
import '../blocs/alarm_guide_event.dart';
import '../blocs/alarm_guide_state.dart';

/// Unified Alarm settings & readiness screen matching Alarm, all set / steps left / off.
class AlarmGuidePage extends StatelessWidget {
  const AlarmGuidePage({super.key, this.permissions});
  final AlarmPermissions? permissions;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) {
      final p = permissions;
      final bloc = p == null ? sl<AlarmGuideBloc>() : AlarmGuideBloc(p, sl());
      return bloc..add(const AlarmGuideStarted());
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
  Widget build(BuildContext context) =>
      BlocConsumer<AlarmGuideBloc, AlarmGuideState>(
        listener: (context, s) {
          final msg = s.feedback;
          if (msg != null) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(msg)));
            context.read<AlarmGuideBloc>().add(
              const AlarmGuideFeedbackCleared(),
            );
          }
        },
        builder: (context, s) {
          final bloc = context.read<AlarmGuideBloc>();
          final c = context.colors;
          final enabled = s.settings.enabled;

          final missingSteps = <_CheckItem>[
            if (s.status.needsExactAlarm)
              _CheckItem(
                title: 'Exact alarms',
                subtitle: 'Rings at the exact shift time',
                onAllow: () => bloc.add(const AlarmGuideExactAlarmRequested()),
              ),
            if (s.status.needsNotifications)
              _CheckItem(
                title: 'Notifications',
                subtitle: 'Shows the shift on your lock screen',
                onAllow: () =>
                    bloc.add(const AlarmGuideNotificationsRequested()),
              ),
            if (s.status.needsFullScreenIntent)
              _CheckItem(
                title: 'Full-screen alert',
                subtitle: 'Wakes your screen',
                onAllow: () =>
                    bloc.add(const AlarmGuideFullScreenIntentRequested()),
              ),
            if (s.status.needsBattery)
              _CheckItem(
                title: 'Battery: unrestricted',
                subtitle: 'Stops your phone closing the alarm',
                onAllow: () =>
                    bloc.add(const AlarmGuideBatterySettingsRequested()),
              ),
            if (s.status.needsAutostart)
              _CheckItem(
                title: 'Autostart',
                subtitle: 'Lets alarms ring when the app is closed',
                onAllow: () => _showAutostartSheet(context),
              ),
          ];

          final previewing = s.previewingKey == s.settings.ringtoneKey;

          return AppPage(
            title: 'Alarm',
            bottom: enabled
                ? SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () =>
                          bloc.add(const AlarmGuideTestAlarmScheduled()),
                      child: const Text('Test alarm in 1 minute'),
                    ),
                  )
                : null,
            children: [
              AppCard(
                padding: EdgeInsets.zero,
                child: AppTile(
                  title: 'Shift alarms',
                  subtitle: 'Rings before every shift',
                  trailing: Switch(
                    value: enabled,
                    onChanged: (v) => bloc.add(AlarmGuideEnabledToggled(v)),
                  ),
                ),
              ),
              if (!enabled)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: c.warningSoft,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Alarms are off',
                        style: context.text.titleMedium?.copyWith(
                          color: c.warning,
                        ),
                      ),
                      Gap.xs,
                      Text(
                        'Nothing will wake you for your shifts.',
                        style: context.text.bodyMedium?.copyWith(
                          color: c.warning,
                        ),
                      ),
                    ],
                  ),
                )
              else if (missingSteps.isEmpty)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: c.successSoft,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.check_rounded, color: c.success),
                      Gap.md,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'You’re all set',
                              style: context.text.titleMedium?.copyWith(
                                color: c.success,
                              ),
                            ),
                            Gap.xs,
                            Text(
                              '${s.status.totalChecks} of ${s.status.totalChecks} checks passed. Alarms are ready to ring.',
                              style: context.text.bodyMedium?.copyWith(
                                color: c.success,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: c.warningSoft,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${missingSteps.length} ${missingSteps.length == 1 ? 'step' : 'steps'} left',
                        style: context.text.titleMedium?.copyWith(
                          color: c.warning,
                        ),
                      ),
                      Gap.xs,
                      Text(
                        '${s.status.passedChecks} of ${s.status.totalChecks} checks done. Without these your alarm may not ring.',
                        style: context.text.bodyMedium?.copyWith(
                          color: c.warning,
                        ),
                      ),
                      Gap.md,
                      for (final step in missingSteps) ...[
                        Row(
                          children: [
                            Text(
                              '!',
                              style: context.text.titleMedium?.copyWith(
                                color: c.warning,
                              ),
                            ),
                            Gap.md,
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    step.title,
                                    style: context.text.titleMedium,
                                  ),
                                  Text(
                                    step.subtitle,
                                    style: context.text.bodyMedium?.copyWith(
                                      color: c.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Gap.sm,
                            FilledButton(
                              onPressed: step.onAllow,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, AppSizes.pill),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.lg,
                                ),
                              ),
                              child: const Text('Allow'),
                            ),
                          ],
                        ),
                        if (step != missingSteps.last) Gap.md,
                      ],
                    ],
                  ),
                ),
              Opacity(
                opacity: enabled ? 1.0 : 0.45,
                child: IgnorePointer(
                  ignoring: !enabled,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ring before my shift',
                        style: context.text.labelMedium?.copyWith(
                          color: c.muted,
                        ),
                      ),
                      Gap.sm,
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          for (final mins in [5, 10, 15, 30])
                            _ChoiceChip(
                              label: '$mins min',
                              selected: s.settings.leadMinutes == mins,
                              enabled: enabled,
                              onTap: () => bloc.add(
                                AlarmGuideLeadMinutesChanged(mins),
                              ),
                            ),
                        ],
                      ),
                      Gap.lg,
                      Text(
                        'Snooze',
                        style: context.text.labelMedium?.copyWith(
                          color: c.muted,
                        ),
                      ),
                      Gap.sm,
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          for (final mins in [0, 5, 10])
                            _ChoiceChip(
                              label: mins == 0 ? 'Off' : '$mins min',
                              selected: s.settings.snoozeMinutes == mins,
                              enabled: enabled,
                              onTap: () => bloc.add(
                                AlarmGuideSnoozeMinutesChanged(mins),
                              ),
                            ),
                        ],
                      ),
                      Gap.lg,
                      AppCard(
                        padding: EdgeInsets.zero,
                        child: AppTile(
                          title: 'Ringtone',
                          subtitle: s.settings.ringtoneName,
                          onTap: () => context.push('/account/alarm/ringtone'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Material(
                                color: c.surfaceSubtle,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () => bloc.add(
                                    AlarmGuidePreviewToggled(
                                      key: s.settings.ringtoneKey,
                                      uri: s.settings.ringtoneUri,
                                    ),
                                  ),
                                  child: SizedBox.square(
                                    dimension: AppSizes.pill,
                                    child: Icon(
                                      previewing
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_outlined,
                                      color: context.scheme.onSurface,
                                    ),
                                  ),
                                ),
                              ),
                              Gap.xs,
                              Icon(Icons.chevron_right, color: c.muted),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      );
}

class _CheckItem {
  const _CheckItem({
    required this.title,
    required this.subtitle,
    required this.onAllow,
  });
  final String title;
  final String subtitle;
  final VoidCallback onAllow;
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bg = selected ? c.primary : c.surface;
    final fg = selected
        ? (enabled ? onColor(c.primary) : c.muted)
        : context.scheme.onSurface;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.pill),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: selected ? c.primary : c.outline),
          ),
          child: Text(
            label,
            style: context.text.labelLarge?.copyWith(
              fontSize: AppFont.body,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}
