import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Text(
      text,
      style: context.text.bodyMedium?.copyWith(
        color: context.colors.muted,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
