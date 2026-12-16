import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/rond_brand_mark.dart';
import '../blocs/auth_bloc.dart';
import '../blocs/auth_event.dart';

/// Shown when a previously logged-in user loses their auth session without logging out.
class SessionEndedPage extends StatelessWidget {
  const SessionEndedPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSizes.maxContentWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.pagePadding),
              child: Column(
                children: [
                  const Spacer(),
                  const RondBrandMark(),
                  Gap.lg,
                  Text(
                    AppStrings.appName,
                    style: context.text.headlineLarge?.copyWith(
                      color: c.primary,
                      fontWeight: AppWeight.bold,
                    ),
                  ),
                  Gap.xs,
                  Text(
                    AppStrings.tagline,
                    style: context.text.bodyLarge?.copyWith(color: c.muted),
                  ),
                  Gap.xl,
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      border: Border.all(color: c.outline),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'You’ve been logged out',
                          style: context.text.titleMedium,
                        ),
                        Gap.xs,
                        Text(
                          'Log in again to keep your schedule up to date.',
                          style: context.text.bodyMedium?.copyWith(
                            color: c.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => context.read<AuthBloc>().add(
                        const AuthSessionEndedAcknowledged(),
                      ),
                      child: const Text(AppStrings.login),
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
