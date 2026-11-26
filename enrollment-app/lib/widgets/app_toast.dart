import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_localizations.dart';

/// Shared feedback for completed actions and failed submissions.
class AppToast extends SnackBar {
  AppToast(String message, {super.key, bool isError = false})
    : super(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        backgroundColor: isError ? AppColors.error : AppColors.ink,
        showCloseIcon: true,
        closeIconColor: Colors.white,
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Builder(
                builder: (context) => Text(
                  context.tr(message),
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      );
}
