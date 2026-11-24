import 'package:flutter/material.dart';

import '../core/app_colors.dart';

class CourseThumb extends StatelessWidget {
  final String category;
  final String? url;
  final double width;
  final double height;
  final Color accent;

  const CourseThumb({
    super.key,
    required this.category,
    required this.width,
    required this.height,
    this.url,
    this.accent = AppColors.muted,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        category == 'english'
            ? Icons.translate
            : category == 'computer'
            ? Icons.computer_outlined
            : Icons.school_outlined,
        size: (height * 0.4).clamp(22, 48),
        color: AppColors.muted,
      ),
    );
    if (url == null) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        url!,
        width: width,
        height: height,
        fit: BoxFit.cover,
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        errorBuilder: (context, error, stack) => fallback,
      ),
    );
  }
}
