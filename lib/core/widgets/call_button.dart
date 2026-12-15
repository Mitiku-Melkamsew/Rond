import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

/// CAL-1: circular soft-blue call action button (or white circle on blue hero cards).
class CallButton extends StatelessWidget {
  const CallButton({
    super.key,
    required this.name,
    required this.phone,
    this.inverse = false,
  });

  final String name;
  final String phone;
  final bool inverse;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return IconButton.filled(
      tooltip: 'Call $name',
      style: IconButton.styleFrom(
        backgroundColor: inverse ? context.scheme.onPrimary : c.primarySoft,
        foregroundColor: c.primary,
        minimumSize: const Size.square(AppSizes.iconButton),
        shape: const CircleBorder(),
      ),
      onPressed: () => launchUrl(Uri(scheme: 'tel', path: phone)),
      icon: const Icon(Icons.phone_outlined, size: AppSizes.icon),
    );
  }
}
