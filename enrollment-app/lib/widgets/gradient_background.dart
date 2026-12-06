import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// Shared paper-like background for the application screens.
class GradientBackground extends StatelessWidget {
  final Widget child;

  const GradientBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    // Reading the theme makes the gradient rebuild when light/dark changes.
    AppColors.apply(Theme.of(context).brightness);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.surface, AppColors.background],
        ),
      ),
      child: SizedBox.expand(child: child),
    );
  }
}
