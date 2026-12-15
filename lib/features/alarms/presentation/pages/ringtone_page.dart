import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_tile.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/grouped_card.dart';
import '../../domain/entities/alarm_settings_data.dart';
import '../blocs/alarm_guide_bloc.dart';
import '../blocs/alarm_guide_event.dart';
import '../blocs/alarm_guide_state.dart';

class RingtonePage extends StatelessWidget {
  const RingtonePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<AlarmGuideBloc>()..add(const AlarmGuideStarted()),
    child: const _RingtoneView(),
  );
}

class _RingtoneView extends StatelessWidget {
  const _RingtoneView();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<AlarmGuideBloc, AlarmGuideState>(
        builder: (context, s) {
          final c = context.colors;
          final bloc = context.read<AlarmGuideBloc>();
          final isCustom = s.settings.ringtoneKey == 'custom';

          return AppPage(
            title: 'Ringtone',
            bottom: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  bloc.add(const AlarmGuidePreviewStopped());
                  context.pop();
                },
                child: const Text('Done'),
              ),
            ),
            children: [
              GroupedCard(
                children: [
                  for (final preset in RingtonePreset.builtIn)
                    _RingtoneRow(
                      name: preset.name,
                      selected: s.settings.ringtoneKey == preset.key,
                      playing: s.previewingKey == preset.key,
                      onSelect: () => bloc.add(
                        AlarmGuideRingtoneSelected(
                          key: preset.key,
                          name: preset.name,
                        ),
                      ),
                      onTogglePreview: () => bloc.add(
                        AlarmGuidePreviewToggled(key: preset.key),
                      ),
                    ),
                ],
              ),
              AppCard(
                padding: EdgeInsets.zero,
                child: AppTile(
                  title: 'From your phone',
                  subtitle: isCustom ? s.settings.ringtoneName : null,
                  badge: isCustom ? 'Selected' : null,
                  showChevron: true,
                  onTap: () => bloc.add(const AlarmGuideCustomRingtonePicked()),
                ),
              ),
              Text(
                'Plays at your phone’s alarm volume.',
                style: context.text.bodyMedium?.copyWith(color: c.muted),
              ),
            ],
          );
        },
      );
}

class _RingtoneRow extends StatelessWidget {
  const _RingtoneRow({
    required this.name,
    required this.selected,
    required this.playing,
    required this.onSelect,
    required this.onTogglePreview,
  });

  final String name;
  final bool selected;
  final bool playing;
  final VoidCallback onSelect;
  final VoidCallback onTogglePreview;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onSelect,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? c.primary : c.muted,
                  width: 2,
                ),
              ),
              padding: const EdgeInsets.all(AppSpacing.xs),
              child: selected
                  ? Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: c.primary,
                      ),
                    )
                  : null,
            ),
            Gap.md,
            Expanded(
              child: Text(name, style: context.text.titleMedium),
            ),
            IconButton(
              tooltip: playing ? 'Stop $name' : 'Play $name',
              constraints: const BoxConstraints(
                minWidth: AppSizes.pill,
                minHeight: AppSizes.pill,
              ),
              onPressed: onTogglePreview,
              icon: Icon(
                playing ? Icons.pause_rounded : Icons.play_arrow_outlined,
                color: context.scheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
