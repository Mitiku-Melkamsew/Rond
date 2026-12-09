import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme_preference.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_tile.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/grouped_card.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../blocs/account_bloc.dart';
import '../blocs/account_event.dart';
import '../blocs/account_state.dart';

class DisplayPage extends StatelessWidget {
  const DisplayPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<AccountBloc>()..add(const AccountStarted()),
    child: const _DisplayView(),
  );
}

class _DisplayView extends StatelessWidget {
  const _DisplayView();

  @override
  Widget build(BuildContext context) => BlocBuilder<AccountBloc, AccountState>(
    builder: (context, s) {
      if (s.loading || s.data == null) {
        return const AppPage(title: 'Display', children: [SkeletonList()]);
      }
      final alarm = s.data!.alarm;
      final c = context.colors;

      return AppPage(
        title: 'Display',
        children: [
          Text(
            'Appearance',
            style: context.text.labelMedium?.copyWith(color: c.muted),
          ),
          Container(
            padding: const EdgeInsets.all(AppSpacing.xs),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: c.outline),
            ),
            child: Row(
              children: [
                for (final mode in AppThemePreference.values)
                  Expanded(
                    child: _AppearanceTab(
                      label: mode.label,
                      selected: alarm.themeMode == mode,
                      onTap: () => context.read<AccountBloc>().add(
                        AccountThemeModeChanged(mode),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Gap.xs,
          GroupedCard(
            children: [
              AppTile(
                title: 'Ethiopian clock',
                subtitle: 'Shows 3:00 for 9:00 PM',
                trailing: Switch(
                  value: alarm.useEthiopianClock,
                  onChanged: (v) => context.read<AccountBloc>().add(
                    AccountEthiopianClockToggled(v),
                  ),
                ),
              ),
              AppTile(
                title: 'Ethiopian calendar',
                subtitle: 'Shows dates like Hidar 28',
                trailing: Switch(
                  value: alarm.useEthiopianCalendar,
                  onChanged: (v) => context.read<AccountBloc>().add(
                    AccountEthiopianCalendarToggled(v),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    },
  );
}

class _AppearanceTab extends StatelessWidget {
  const _AppearanceTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(AppRadius.md);
    return Material(
      color: selected ? c.primary : Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.minTap),
          alignment: Alignment.center,
          child: Text(
            label,
            style: context.text.titleMedium?.copyWith(
              color: selected ? onColor(c.primary) : c.muted,
            ),
          ),
        ),
      ),
    );
  }
}
