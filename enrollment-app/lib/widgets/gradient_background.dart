import 'package:flutter/material.dart';

/// Shared plain background for the application screens.
class GradientBackground extends StatelessWidget {
  final Widget child;

  const GradientBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.white,
    child: SizedBox.expand(child: child),
  );
}
