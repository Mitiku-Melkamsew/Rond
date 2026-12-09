import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/gap.dart';

class AvailabilitySavedArgs {
  const AvailabilitySavedArgs({
    required this.becameAvailable,
    required this.syncedOnline,
    this.coordinatorName,
    this.coordinatorPhone,
    this.affectedSummary,
  });

  final bool becameAvailable;
  final bool syncedOnline;
  final String? coordinatorName;
  final String? coordinatorPhone;
  final String? affectedSummary;
}

/// Confirmation screen for Saved, call coordinator / Saved offline / Available again.
class AvailabilitySavedPage extends StatelessWidget {
  const AvailabilitySavedPage({super.key, required this.args});

  final AvailabilitySavedArgs args;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasCoordinator =
        args.coordinatorName != null &&
        args.coordinatorPhone != null &&
        args.coordinatorPhone!.isNotEmpty;
    final coordFirst = args.coordinatorName?.split(' ').first ?? 'coordinator';

    final IconData icon;
    final Color iconBg;
    final Color iconFg;
    final String title;
    final String body;

    if (args.becameAvailable) {
      icon = Icons.check_rounded;
      iconBg = c.successSoft;
      iconFg = c.success;
      title = 'You’re available again';
      body =
          'Let $coordFirst know so they can plan shifts for you.';
    } else if (!args.syncedOnline) {
      icon = Icons.cloud_off_outlined;
      iconBg = c.warningSoft;
      iconFg = c.warning;
      title = 'Saved on your phone';
      body =
          'It hasn’t reached $coordFirst yet. Call now. We’ll send it when you’re online.';
    } else {
      icon = Icons.check_rounded;
      iconBg = c.successSoft;
      iconFg = c.success;
      title = 'Saved. Now call $coordFirst';
      body = args.affectedSummary != null
          ? 'A quick call helps your coordinator plan cover for ${args.affectedSummary}.'
          : 'A quick call helps your coordinator plan shifts.';
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.pagePadding),
              child: Column(
                children: [
                  const Spacer(),
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: iconBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: iconFg, size: 32),
                  ),
                  Gap.lg,
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: context.text.headlineMedium,
                  ),
                  Gap.sm,
                  Text(
                    body,
                    textAlign: TextAlign.center,
                    style: context.text.bodyLarge?.copyWith(color: c.muted),
                  ),
                  const Spacer(),
                  if (hasCoordinator) ...[
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => launchUrl(
                          Uri(scheme: 'tel', path: args.coordinatorPhone),
                        ),
                        icon: const Icon(Icons.phone_outlined),
                        label: Text('Call $coordFirst · Coordinator'),
                      ),
                    ),
                    Gap.sm,
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonal(
                      onPressed: () => context.go('/places'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(AppSizes.minTap),
                        backgroundColor: c.surfaceSubtle,
                        foregroundColor: context.scheme.onSurface,
                      ),
                      child: const Text('Done'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
