import 'package:flutter/material.dart';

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
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Color(0xFF353941),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Semantics(label: label, child: child),
      ],
    );
  }
}
