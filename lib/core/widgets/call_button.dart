import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

/// CAL-1: opens the phone dialer with the number filled in. Works offline.
class CallButton extends StatelessWidget {
  const CallButton({super.key, required this.name, required this.phone});
  final String name;
  final String phone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return IconButton.filled(
      tooltip: 'Call $name',
      style: IconButton.styleFrom(
        backgroundColor: c.success,
        foregroundColor: onColor(c.success),
        minimumSize: const Size.square(AppSizes.iconButton),
      ),
      onPressed: () => launchUrl(Uri(scheme: 'tel', path: phone)),
      icon: const Icon(Icons.phone, size: AppSizes.icon),
    );
  }
}
