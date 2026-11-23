import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_theme.dart';

/// CAL-1: opens the phone dialer with the number filled in. Works offline.
class CallButton extends StatelessWidget {
  const CallButton({super.key, required this.name, required this.phone});
  final String name;
  final String phone;

  @override
  Widget build(BuildContext context) => IconButton.filled(
    tooltip: 'Call $name',
    style: IconButton.styleFrom(
      backgroundColor: AppColors.ok,
      foregroundColor: const Color(0xFF0B2A1C),
      minimumSize: const Size(44, 44),
    ),
    onPressed: () => launchUrl(Uri(scheme: 'tel', path: phone)),
    icon: const Icon(Icons.phone),
  );
}
