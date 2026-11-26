import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../blocs/time_zone_bloc.dart';
import '../blocs/time_zone_event.dart';
import '../blocs/time_zone_state.dart';

/// A-1: the one community time zone (default East Africa Time, Africa/Nairobi).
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
  final _zone = TextEditingController();
  bool _seeded = false;

  @override
  void dispose() {
    _zone.dispose();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<TimeZoneBloc, TimeZoneState>(
    listener: (context, s) {
      if (!_seeded && !s.loading) {
        _seeded = true;
        _zone.text = s.zone;
      }
      if (s.done) context.pop();
    },
    builder: (context, s) {
      if (s.loading) {
        return const AppPage(
          title: 'Community time zone',
          children: [SkeletonList()],
        );
      }
      if (!_seeded) {
        _seeded = true;
        _zone.text = s.zone;
      }
      return AppPage(
        title: 'Community time zone',
        bottom: OnlineBuilder(
          builder: (_, online) => FilledButton(
            onPressed: s.busy || !online
                ? null
                : () => context.read<TimeZoneBloc>().add(
                    TimeZoneSubmitted(_zone.text),
                  ),
            child: const Text('Save'),
          ),
        ),
        children: [
          const OfflineBanner(),
          if (s.error != null) InfoBanner(s.error!, tone: Tone.danger),
          AppTextField(
            label: 'Time zone',
            controller: _zone,
            hint: 'Africa/Nairobi',
          ),
          Text(
            'East Africa Time (UTC+3). All shifts and alarms use this time zone. Only the general admin can change it.',
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.muted,
            ),
          ),
        ],
      );
    },
  );
}
