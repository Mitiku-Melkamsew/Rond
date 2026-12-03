import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../../core/widgets/shift_time_fields.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../blocs/place_form_bloc.dart';
import '../blocs/place_form_event.dart';
import '../blocs/place_form_state.dart';

/// PLC-1: create a place with its first watch slot (start and end time).
class AddPlacePage extends StatelessWidget {
  const AddPlacePage({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => sl<PlaceFormBloc>(), child: const _Form());
}

class _Form extends StatefulWidget {
  const _Form();

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  final _name = TextEditingController();
  TimeOfDay _start = const TimeOfDay(hour: 18, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 21, minute: 0);
  bool _afterMidnight = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  int get _durationMinutes {
    final s = _start.hour * 60 + _start.minute;
    final e = _end.hour * 60 + _end.minute;
    final diff = e - s;
    return diff > 0 ? diff : diff + 1440;
  }

  void _save(BuildContext context) {
    if (!ensureOnline(context)) return;
    context.read<PlaceFormBloc>().add(
      PlaceFormSubmitted(
        name: _name.text,
        firstSlotStart: Duration(hours: _start.hour, minutes: _start.minute),
        firstSlotDayOffset: _afterMidnight ? 1 : 0,
        firstSlotMinutes: _durationMinutes,
      ),
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<PlaceFormBloc, PlaceFormState>(
    listener: (context, s) {
      final id = s.createdPlaceId;
      if (id != null) {
        context.pushReplacement('/manage/place/$id');
      }
    },
    builder: (context, s) => AppPage(
      title: 'Add place',
      bottom: OnlineBuilder(
        builder: (_, online) => FilledButton(
          onPressed: s.busy || !online ? null : () => _save(context),
          child: const Text('Save place'),
        ),
      ),
      children: [
        const OfflineBanner(),
        if (s.error != null) InfoBanner(s.error!, tone: Tone.danger),
        AppTextField(label: 'Place name', controller: _name),
        const SectionLabel('First watch shift'),
        ShiftTimeFields(
          start: _start,
          end: _end,
          afterMidnight: _afterMidnight,
          onChanged: ({required start, required end, required afterMidnight}) {
            setState(() {
              _start = start;
              _end = end;
              _afterMidnight = afterMidnight;
            });
          },
        ),
        Text(
          'After saving, you can add guards and configure the nightly schedule.',
          style: context.text.bodySmall?.copyWith(color: context.colors.muted),
        ),
      ],
    ),
  );
}
