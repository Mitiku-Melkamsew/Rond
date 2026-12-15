import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/guard_tile.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/status_icon_circle.dart';
import '../blocs/edit_shift_bloc.dart';
import '../blocs/edit_shift_event.dart';
import '../blocs/edit_shift_state.dart';
import 'quick_replace_sheet.dart';

Future<void> showQuickDoneSheet(
  BuildContext context,
  QuickReplaceOutcome outcome,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => BlocProvider(
    create: (_) => sl<EditShiftBloc>()..add(EditShiftStarted(outcome.shiftId)),
    child: QuickDoneSheet(outcome: outcome),
  ),
);

/// Screenshot 4 ("Done"): confirms assignment with one-tap Call buttons and instant Undo.
class QuickDoneSheet extends StatefulWidget {
  const QuickDoneSheet({super.key, required this.outcome});

  final QuickReplaceOutcome outcome;

  @override
  State<QuickDoneSheet> createState() => _QuickDoneSheetState();
}

class _QuickDoneSheetState extends State<QuickDoneSheet> {
  bool _undid = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return BlocConsumer<EditShiftBloc, EditShiftState>(
      listenWhen: (a, b) => _undid && a.saving && !b.saving && b.error == null,
      listener: (context, _) => Navigator.pop(context),
      builder: (context, s) => AppSheet(
        children: [
          const Center(
            child: StatusIconCircle(
              icon: Icons.check,
              tone: Tone.success,
              size: 52,
            ),
          ),
          Gap.md,
          Text(
            'Done',
            style: context.text.titleLarge,
            textAlign: TextAlign.center,
          ),
          Gap.xs,
          Text(
            'Call them now so they know.',
            style: context.text.bodyMedium?.copyWith(color: c.muted),
            textAlign: TextAlign.center,
          ),
          if (s.error != null) ...[
            Gap.md,
            InfoBanner(s.error!, tone: Tone.danger),
          ],
          Gap.md,
          for (final r in widget.outcome.rows)
            GuardTile(
              name: r.name,
              phone: r.phone,
              subtitle: r.description,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            ),
          Gap.lg,
          FilledButton(
            onPressed: s.saving ? null : () => Navigator.pop(context),
            child: const Text('Done'),
          ),
          Gap.xs,
          TextButton(
            onPressed: s.saving || !s.initialized
                ? null
                : () {
                    setState(() => _undid = true);
                    context.read<EditShiftBloc>().add(
                      EditShiftGuardsRestored(widget.outcome.previousGuardIds),
                    );
                  },
            child: const Text('Undo'),
          ),
        ],
      ),
    );
  }
}
