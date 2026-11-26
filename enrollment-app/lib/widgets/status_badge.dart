import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_localizations.dart';

class StatusBadge extends StatelessWidget {
  final String status;
  final String label;

  const StatusBadge({super.key, required this.status, required this.label});

  static Color colorFor(String status) => switch (status) {
    'approved' => AppColors.ink,
    'pending' => AppColors.warning,
    'rejected' => AppColors.error,
    _ => AppColors.muted, // dropped
  };

  @override
  Widget build(BuildContext context) {
    final color = colorFor(status);
    final isPending = status == 'pending';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: isPending ? color : AppColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: isPending ? color : AppColors.line),
      ),
      child: Text(
        context.tr(label),
        style: TextStyle(
          color: isPending ? Colors.white : color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
