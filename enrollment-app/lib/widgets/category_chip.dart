import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_localizations.dart';

class CategoryChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback? onTap;

  const CategoryChip({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.color = AppColors.primary,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: Text(
      context.tr(label),
      strutStyle: const StrutStyle(
        fontFamily: 'NotoSansKhmer',
        fontSize: 14,
        forceStrutHeight: true,
      ),
    ),
    avatar: Icon(
      icon,
      size: 18,
      color: selected ? Colors.white : AppColors.muted,
    ),
    selected: selected,
    selectedColor: AppColors.ink,
    side: BorderSide(color: selected ? AppColors.ink : AppColors.line),
    labelStyle: TextStyle(
      fontSize: 14,
      color: selected ? Colors.white : AppColors.ink,
      fontWeight: FontWeight.w500,
    ),
    onSelected: onTap == null ? null : (_) => onTap!(),
  );
}
