import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

/// Rounded square Rond night-watch emblem shown on launch and session screens.
class RondBrandMark extends StatelessWidget {
  const RondBrandMark({super.key, this.size = 84});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: c.primaryBorder, width: 1.2),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.rotate(
            angle: -0.35,
            child: Icon(
              Icons.nightlight_round,
              size: size * 0.48,
              color: c.primary,
            ),
          ),
          Positioned(
            top: size * 0.23,
            right: size * 0.23,
            child: Container(
              width: size * 0.08,
              height: size * 0.08,
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? context.scheme.onSurface
                    : c.primary,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
