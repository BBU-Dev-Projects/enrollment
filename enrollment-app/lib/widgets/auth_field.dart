import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// Keeps the field label visible while entering text.
class AuthField extends StatelessWidget {
  final String label;
  final Widget child;

  const AuthField({super.key, required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
              letterSpacing: 0.1,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Semantics(label: label, child: child),
      ],
    );
  }
}
