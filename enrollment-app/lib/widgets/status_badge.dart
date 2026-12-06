import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_localizations.dart';

class StatusBadge extends StatelessWidget {
  final String status;
  final String label;

  const StatusBadge({super.key, required this.status, required this.label});

  static Color colorFor(String status) => switch (status) {
    'approved' => AppColors.success,
    'pending' => AppColors.warning,
    'rejected' => AppColors.error,
    _ => AppColors.muted, // dropped
  };

  @override
  Widget build(BuildContext context) {
    final color = colorFor(status);
    final isPending = status == 'pending';
    final isApproved = status == 'approved';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: isPending
            ? color
            : isApproved
            ? color.withValues(alpha: 0.12)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isPending
              ? color
              : isApproved
              ? color.withValues(alpha: 0.2)
              : AppColors.line,
        ),
      ),
      child: Text(
        context.tr(label),
        style: TextStyle(
          color: isPending ? AppColors.onInk : color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
