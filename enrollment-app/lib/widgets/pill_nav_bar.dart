import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_localizations.dart';

class PillNavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const PillNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
}

/// Compact floating navigation with neutral outlines and one active accent.
class PillNavBar extends StatelessWidget {
  final int index;
  final List<PillNavItem> items;
  final ValueChanged<int> onSelected;

  const PillNavBar({
    super.key,
    required this.index,
    required this.items,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.fromLTRB(20, 6, 20, 8),
    child: Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.line),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: MediaQuery.removePadding(
          context: context,
          removeBottom: true,
          child: NavigationBarTheme(
            data: NavigationBarTheme.of(context).copyWith(
              indicatorColor: Colors.transparent,
              labelTextStyle: WidgetStateProperty.all(
                TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              iconTheme: WidgetStateProperty.resolveWith(
                (states) => IconThemeData(
                  size: 22,
                  color: states.contains(WidgetState.selected)
                      ? AppColors.ink
                      : AppColors.muted,
                ),
              ),
            ),
            child: NavigationBar(
              height: 56,
              animationDuration: const Duration(milliseconds: 240),
              backgroundColor: Colors.transparent,
              labelBehavior:
                  NavigationDestinationLabelBehavior.onlyShowSelected,
              selectedIndex: index,
              onDestinationSelected: onSelected,
              destinations: [
                for (final item in items)
                  NavigationDestination(
                    icon: Icon(item.icon),
                    selectedIcon: Icon(item.selectedIcon),
                    label: context.tr(item.label),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
