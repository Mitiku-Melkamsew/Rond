import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/shift_time_fields.dart';
import '../../../places/domain/entities/slot.dart';

typedef SlotInput = ({Duration start, int offset, int minutes});

class SlotDialog extends StatefulWidget {
  const SlotDialog({super.key, this.existing});
  final Slot? existing;

  @override
  State<SlotDialog> createState() => _SlotDialogState();
}

class _SlotDialogState extends State<SlotDialog> {
  late TimeOfDay _start = widget.existing == null
      ? const TimeOfDay(hour: 18, minute: 0)
      : TimeOfDay(
          hour: widget.existing!.startTime.inHours,
          minute: widget.existing!.startTime.inMinutes % 60,
        );
  late TimeOfDay _end = () {
    if (widget.existing == null) return const TimeOfDay(hour: 21, minute: 0);
    final total =
        widget.existing!.startTime.inMinutes + widget.existing!.durationMinutes;
    return TimeOfDay(hour: (total ~/ 60) % 24, minute: total % 60);
  }();
  late bool _after = (widget.existing?.startDayOffset ?? 0) == 1;

  int get _durationMinutes {
    final s = _start.hour * 60 + _start.minute;
    final e = _end.hour * 60 + _end.minute;
    final diff = e - s;
    return diff > 0 ? diff : diff + 1440;
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.existing == null ? 'Add default shift' : 'Edit default shift',
    ),
    actionsAlignment: MainAxisAlignment.end,
    content: SingleChildScrollView(
      child: ShiftTimeFields(
        start: _start,
        end: _end,
        afterMidnight: _after,
        showPresets: widget.existing == null,
        onChanged: ({required start, required end, required afterMidnight}) {
          setState(() {
            _start = start;
            _end = end;
            _after = afterMidnight;
          });
        },
      ),
    ),
    actions: [
      Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: FilledButton(
              onPressed: () => Navigator.pop<SlotInput>(context, (
                start: Duration(hours: _start.hour, minutes: _start.minute),
                offset: _after ? 1 : 0,
                minutes: _durationMinutes,
              )),
              child: const Text('Save'),
            ),
          ),
        ],
      ),
    ],
  );
}
