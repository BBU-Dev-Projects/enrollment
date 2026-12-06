import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// Compact overflow action used in the corner of list cards.
class CardMenuButton<T> extends StatelessWidget {
  final String tooltip;
  final bool enabled;
  final ValueChanged<T> onSelected;
  final List<PopupMenuEntry<T>> Function(BuildContext context) itemBuilder;

  const CardMenuButton({
    super.key,
    required this.tooltip,
    required this.onSelected,
    required this.itemBuilder,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) => PopupMenuButton<T>(
    tooltip: tooltip,
    enabled: enabled,
    offset: const Offset(0, 4),
    onSelected: onSelected,
    itemBuilder: itemBuilder,
    child: Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
      ),
      child: const Icon(Icons.more_horiz_rounded, size: 20),
    ),
  );
}
