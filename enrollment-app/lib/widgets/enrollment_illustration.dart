import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// A decorative preview of the course cards that will appear after enrollment.
class EnrollmentIllustration extends StatelessWidget {
  const EnrollmentIllustration({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 224,
    height: 144,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 200,
          height: 128,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(40),
          ),
        ),
        Positioned(
          top: 14,
          left: 36,
          right: 20,
          child: Transform.rotate(
            angle: 0.08,
            child: Container(
              height: 88,
              decoration: BoxDecoration(
                color: const Color(0xFFE5E7EB),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
        ),
        Positioned(
          left: 12,
          right: 28,
          top: 38,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: AppColors.line),
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0F181B22),
                  blurRadius: 20,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.menu_book_rounded,
                    color: AppColors.ink,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _line(76, const Color(0xFF9CA3AF)),
                      const SizedBox(height: 8),
                      _line(52, AppColors.line),
                      const SizedBox(height: 8),
                      _line(36, const Color(0xFFE5E7EB)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _line(double width, Color color) => Container(
    width: width,
    height: 6,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(3),
    ),
  );
}
