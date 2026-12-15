import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../blocs/time_zone_bloc.dart';
import '../blocs/time_zone_event.dart';
import '../blocs/time_zone_state.dart';

/// A-1: the one community time zone (default Ethiopia, Africa/Addis_Ababa).
class TimeZonePage extends StatelessWidget {
  const TimeZonePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<TimeZoneBloc>()..add(const TimeZoneStarted()),
    child: const _TimeZoneView(),
  );
}

class _TimeZoneView extends StatefulWidget {
  const _TimeZoneView();

  @override
  State<_TimeZoneView> createState() => _TimeZoneViewState();
}

class _TimeZoneViewState extends State<_TimeZoneView> {
  static const _eatZone = 'Africa/Addis_Ababa';
  final _zone = TextEditingController();
  bool _seeded = false;
  bool _otherSelected = false;

  @override
  void dispose() {
    _zone.dispose();
    super.dispose();
  }

  void _selectEat() {
    setState(() {
      _otherSelected = false;
      _zone.text = _eatZone;
    });
  }

  void _selectOther() {
    setState(() {
      _otherSelected = true;
      if (_zone.text == _eatZone) {
        _zone.text = '';
      }
    });
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<TimeZoneBloc, TimeZoneState>(
    listener: (context, s) {
      if (!_seeded && !s.loading) {
        _seeded = true;
        _zone.text = s.zone;
        _otherSelected = s.zone != _eatZone;
      }
      if (s.done) context.pop();
    },
    builder: (context, s) {
      if (s.loading) {
        return const AppPage(
          title: 'Time zone',
          headingSubtitle: 'Admin · shared by everyone',
          children: [SkeletonList()],
        );
      }
      if (!_seeded) {
        _seeded = true;
        _zone.text = s.zone;
        _otherSelected = s.zone != _eatZone;
      }
      final eatSelected = !_otherSelected;
      return AppPage(
        title: 'Time zone',
        headingSubtitle: 'Admin · shared by everyone',
        bottom: OnlineBuilder(
          builder: (_, online) => FilledButton(
            onPressed: s.busy || !online
                ? null
                : () => context.read<TimeZoneBloc>().add(
                    TimeZoneSubmitted(
                      eatSelected ? _eatZone : _zone.text.trim(),
                    ),
                  ),
            child: const Text('Save time zone'),
          ),
        ),
        children: [
          const OfflineBanner(),
          if (s.error != null) InfoBanner(s.error!, tone: Tone.danger),
          _ZoneOptionCard(
            selected: eatSelected,
            title: 'East Africa Time',
            subtitle: 'UTC+3 · Addis Ababa',
            onTap: _selectEat,
          ),
          _ZoneOptionCard(
            selected: _otherSelected,
            title: 'Other zone',
            subtitle: _otherSelected && _zone.text.isNotEmpty
                ? _zone.text
                : 'Choose from list',
            onTap: _selectOther,
          ),
          if (_otherSelected) ...[
            Gap.xs,
            AppTextField(
              label: 'IANA time zone',
              controller: _zone,
              hint: 'Africa/Nairobi',
            ),
          ],
          Text(
            'Changing it moves every shift. Alarms still ring at the matching local time.',
            style: context.text.bodySmall?.copyWith(
              color: context.colors.muted,
            ),
          ),
        ],
      );
    },
  );
}

class _ZoneOptionCard extends StatelessWidget {
  const _ZoneOptionCard({
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final bool selected;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppCard(
      onTap: onTap,
      showBorder: selected,
      borderColor: selected ? context.scheme.primary : null,
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? context.scheme.primary : Colors.transparent,
              border: selected
                  ? null
                  : Border.all(color: c.outline, width: 1.5),
            ),
            child: selected
                ? Icon(Icons.check, size: 18, color: context.scheme.onPrimary)
                : null,
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.text.titleMedium),
                Text(
                  subtitle,
                  style: context.text.bodySmall?.copyWith(color: c.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
