import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/call_button.dart';

class GuardTile extends StatelessWidget {
  const GuardTile({
    super.key,
    required this.name,
    required this.phone,
    this.subtitle,
  });
  final String name;
  final String phone;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                subtitle == null ? phone : '$phone · $subtitle',
                style: const TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            ],
          ),
        ),
        CallButton(name: name, phone: phone),
      ],
    ),
  );
}
