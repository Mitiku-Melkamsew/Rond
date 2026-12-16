import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'app_text_field.dart';

/// Asks for one line of text. Returns null when cancelled.
Future<String?> promptDialog(
  BuildContext context, {
  required String title,
  required String label,
  String initial = '',
  bool obscure = false,
  String confirmLabel = 'Save',
  String? helper,
}) => showDialog<String>(
  context: context,
  builder: (_) => _PromptDialog(
    title: title,
    label: label,
    initial: initial,
    obscure: obscure,
    confirmLabel: confirmLabel,
    helper: helper,
  ),
);

class _PromptDialog extends StatefulWidget {
  const _PromptDialog({
    required this.title,
    required this.label,
    required this.initial,
    required this.obscure,
    required this.confirmLabel,
    this.helper,
  });
  final String title;
  final String label;
  final String initial;
  final bool obscure;
  final String confirmLabel;
  final String? helper;

  @override
  State<_PromptDialog> createState() => _PromptDialogState();
}

class _PromptDialogState extends State<_PromptDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    actionsAlignment: MainAxisAlignment.end,
    content: AppTextField(
      label: widget.label,
      controller: _controller,
      obscure: widget.obscure,
      helper: widget.helper,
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
              onPressed: () => Navigator.pop(context, _controller.text),
              child: Text(widget.confirmLabel),
            ),
          ),
        ],
      ),
    ],
  );
}
