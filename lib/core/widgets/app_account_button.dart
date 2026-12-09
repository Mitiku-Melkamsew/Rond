import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

/// Rounded account button matching [AppBackButton] in the tab header.
class AppAccountButton extends StatelessWidget {
  const AppAccountButton({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: 'Account',
      excludeSemantics: true,
      child: Tooltip(
        message: 'Account',
        child: Material(
          color: c.surfaceSubtle,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed ?? () => context.push('/account'),
            child: SizedBox.square(
              dimension: AppSizes.pill,
              child: Icon(
                Icons.person_outline_rounded,
                size: AppSizes.iconMedium,
                color: context.scheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
