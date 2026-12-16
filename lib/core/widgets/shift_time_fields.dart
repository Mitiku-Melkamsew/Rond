import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../time/ethiopian_calendar.dart';
import '../time/time_formatter.dart';
import 'gap.dart';

/// Fast inline time inputs, AM/PM (or Ethiopian Day/Night) toggles, duration
/// chips, and watch presets for creating or editing a shift slot.
class ShiftTimeFields extends StatefulWidget {
  const ShiftTimeFields({
    super.key,
    required this.start,
    required this.end,
    required this.afterMidnight,
    required this.onChanged,
    this.showPresets = true,
  });

  final TimeOfDay start;
  final TimeOfDay end;
  final bool afterMidnight;
  final bool showPresets;
  final void Function({
    required TimeOfDay start,
    required TimeOfDay end,
    required bool afterMidnight,
  })
  onChanged;

  @override
  State<ShiftTimeFields> createState() => _ShiftTimeFieldsState();
}

class _ShiftTimeFieldsState extends State<ShiftTimeFields> {
  static const _presets =
      <({String stdLabel, TimeOfDay start, TimeOfDay end, bool afterMidnight})>[
        (
          stdLabel: '6–9 PM',
          start: TimeOfDay(hour: 18, minute: 0),
          end: TimeOfDay(hour: 21, minute: 0),
          afterMidnight: false,
        ),
        (
          stdLabel: '9 PM–12 AM',
          start: TimeOfDay(hour: 21, minute: 0),
          end: TimeOfDay(hour: 0, minute: 0),
          afterMidnight: false,
        ),
        (
          stdLabel: '12–3 AM',
          start: TimeOfDay(hour: 0, minute: 0),
          end: TimeOfDay(hour: 3, minute: 0),
          afterMidnight: true,
        ),
        (
          stdLabel: '3–6 AM',
          start: TimeOfDay(hour: 3, minute: 0),
          end: TimeOfDay(hour: 6, minute: 0),
          afterMidnight: true,
        ),
      ];

  int get _durationMinutes {
    final s = widget.start.hour * 60 + widget.start.minute;
    final e = widget.end.hour * 60 + widget.end.minute;
    final diff = e - s;
    return diff > 0 ? diff : diff + 1440;
  }

  void _applyDuration(int hours) {
    final total =
        (widget.start.hour * 60 + widget.start.minute + hours * 60) % 1440;
    widget.onChanged(
      start: widget.start,
      end: TimeOfDay(hour: total ~/ 60, minute: total % 60),
      afterMidnight: widget.afterMidnight,
    );
  }

  String _presetLabel(
    ({String stdLabel, TimeOfDay start, TimeOfDay end, bool afterMidnight}) p,
  ) {
    if (!TimeFormatter.useEthiopianClock) return p.stdLabel;
    final s = DateTime(2000, 1, 1, p.start.hour, p.start.minute);
    final e = DateTime(2000, 1, 1, p.end.hour, p.end.minute);
    return TimeFormatter.range(s, e);
  }

  @override
  Widget build(BuildContext context) {
    final dur = _durationMinutes;
    final startDt = DateTime(
      2000,
      1,
      1,
      widget.start.hour,
      widget.start.minute,
    );
    final endDt = DateTime(2000, 1, 1, widget.end.hour, widget.end.minute);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showPresets) ...[
          Text(
            'Quick presets',
            style: context.text.bodySmall?.copyWith(
              color: context.colors.muted,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              for (final p in _presets)
                ChoiceChip(
                  label: Text(_presetLabel(p)),
                  selected:
                      widget.start == p.start &&
                      widget.end == p.end &&
                      widget.afterMidnight == p.afterMidnight,
                  onSelected: (_) => widget.onChanged(
                    start: p.start,
                    end: p.end,
                    afterMidnight: p.afterMidnight,
                  ),
                ),
            ],
          ),
          Gap.md,
        ],
        _TimeInputRow(
          label: 'Starts',
          value: widget.start,
          onChanged: (t) => widget.onChanged(
            start: t,
            end: widget.end,
            afterMidnight: widget.showPresets
                ? t.hour < 12
                : widget.afterMidnight,
          ),
        ),
        Gap.sm,
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Length:',
              style: context.text.bodySmall?.copyWith(
                color: context.colors.muted,
              ),
            ),
            for (final h in const [2, 3, 4, 6])
              ChoiceChip(
                label: Text('${h}h'),
                selected: dur == h * 60,
                onSelected: (_) => _applyDuration(h),
              ),
          ],
        ),
        Gap.sm,
        _TimeInputRow(
          label: 'Ends',
          value: widget.end,
          onChanged: (t) => widget.onChanged(
            start: widget.start,
            end: t,
            afterMidnight: widget.afterMidnight,
          ),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Starts after midnight'),
          value: widget.afterMidnight,
          onChanged: (v) => widget.onChanged(
            start: widget.start,
            end: widget.end,
            afterMidnight: v ?? false,
          ),
        ),
        Text(
          '${TimeFormatter.range(startDt, endDt)} · ${TimeFormatter.duration(dur)} · ${widget.afterMidnight ? 'After midnight' : 'Same evening'}',
          style: context.text.bodySmall?.copyWith(
            color: context.colors.muted,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _TimeInputRow extends StatefulWidget {
  const _TimeInputRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final TimeOfDay value;
  final ValueChanged<TimeOfDay> onChanged;

  @override
  State<_TimeInputRow> createState() => _TimeInputRowState();
}

class _TimeInputRowState extends State<_TimeInputRow> {
  late final TextEditingController _hourCtrl = TextEditingController();
  late final TextEditingController _minCtrl = TextEditingController();
  final FocusNode _hourFocus = FocusNode();
  final FocusNode _minFocus = FocusNode();

  bool get _eth => TimeFormatter.useEthiopianClock;

  @override
  void initState() {
    super.initState();
    _syncControllersFromValue();
    _hourFocus.addListener(() {
      if (!_hourFocus.hasFocus) _syncControllersFromValue();
    });
    _minFocus.addListener(() {
      if (!_minFocus.hasFocus) _syncControllersFromValue();
    });
  }

  @override
  void didUpdateWidget(covariant _TimeInputRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value &&
        !_hourFocus.hasFocus &&
        !_minFocus.hasFocus) {
      _syncControllersFromValue();
    }
  }

  @override
  void dispose() {
    _hourCtrl.dispose();
    _minCtrl.dispose();
    _hourFocus.dispose();
    _minFocus.dispose();
    super.dispose();
  }

  ({int hour12, int minute, bool secondHalf}) _parts(TimeOfDay t) {
    if (_eth) {
      final e = EthiopianClock.from24h(t.hour, t.minute);
      return (
        hour12: e.hour,
        minute: e.minute,
        secondHalf: e.period == EthDayPeriod.night,
      );
    }
    final h12 = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    return (
      hour12: h12,
      minute: t.minute,
      secondHalf: t.period == DayPeriod.pm,
    );
  }

  void _syncControllersFromValue() {
    final p = _parts(widget.value);
    final hText = '${p.hour12}';
    final mText = p.minute.toString().padLeft(2, '0');
    if (_hourCtrl.text != hText) _hourCtrl.text = hText;
    if (_minCtrl.text != mText) _minCtrl.text = mText;
  }

  TimeOfDay _toTimeOfDay(int hour12, int minute, bool secondHalf) {
    final safeMin = minute.clamp(0, 59);
    if (_eth) {
      return EthiopianClock.toStandardTimeOfDay(
        hour12.clamp(1, 12),
        safeMin,
        secondHalf ? EthDayPeriod.night : EthDayPeriod.day,
      );
    }
    final hMod = hour12.clamp(1, 12) % 12;
    final h24 = secondHalf ? hMod + 12 : hMod;
    return TimeOfDay(hour: h24, minute: safeMin);
  }

  void _onHourTextChanged(String raw) {
    final parsed = int.tryParse(raw);
    if (parsed == null) return;
    final p = _parts(widget.value);
    if (!_eth && (parsed == 0 || (parsed >= 13 && parsed <= 23))) {
      // Allow fast 24h shorthand typing (e.g. 18 -> 6 PM, 0 -> 12 AM).
      widget.onChanged(TimeOfDay(hour: parsed, minute: p.minute));
      return;
    }
    if (parsed >= 1 && parsed <= 12) {
      widget.onChanged(_toTimeOfDay(parsed, p.minute, p.secondHalf));
    }
  }

  void _onMinTextChanged(String raw) {
    final parsed = int.tryParse(raw);
    if (parsed == null || parsed < 0 || parsed > 59) return;
    final p = _parts(widget.value);
    widget.onChanged(_toTimeOfDay(p.hour12, parsed, p.secondHalf));
  }

  @override
  Widget build(BuildContext context) {
    final p = _parts(widget.value);
    final firstLabel = _eth ? 'Day' : 'AM';
    final secondLabel = _eth ? 'Night' : 'PM';

    return Row(
      children: [
        SizedBox(
          width: 48,
          child: Text(
            widget.label,
            style: context.text.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        SizedBox(
          width: 52,
          child: TextField(
            controller: _hourCtrl,
            focusNode: _hourFocus,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 2,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: context.text.titleMedium?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            decoration: const InputDecoration(
              counterText: '',
              contentPadding: EdgeInsets.symmetric(
                vertical: AppSpacing.md,
                horizontal: AppSpacing.sm,
              ),
              hintText: 'HH',
            ),
            onTap: () => _hourCtrl.selection = TextSelection(
              baseOffset: 0,
              extentOffset: _hourCtrl.text.length,
            ),
            onChanged: _onHourTextChanged,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Text(':', style: context.text.titleMedium),
        ),
        SizedBox(
          width: 52,
          child: TextField(
            controller: _minCtrl,
            focusNode: _minFocus,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 2,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: context.text.titleMedium?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            decoration: const InputDecoration(
              counterText: '',
              contentPadding: EdgeInsets.symmetric(
                vertical: AppSpacing.md,
                horizontal: AppSpacing.sm,
              ),
              hintText: 'MM',
            ),
            onTap: () => _minCtrl.selection = TextSelection(
              baseOffset: 0,
              extentOffset: _minCtrl.text.length,
            ),
            onChanged: _onMinTextChanged,
          ),
        ),
        Gap.sm,
        Expanded(
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            ),
            segments: [
              ButtonSegment(value: false, label: Text(firstLabel)),
              ButtonSegment(value: true, label: Text(secondLabel)),
            ],
            selected: {p.secondHalf},
            onSelectionChanged: (v) =>
                widget.onChanged(_toTimeOfDay(p.hour12, p.minute, v.first)),
          ),
        ),
      ],
    );
  }
}
