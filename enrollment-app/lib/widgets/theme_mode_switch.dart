import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_localizations.dart';
import '../providers/theme_provider.dart';

/// Header shortcut that flips light and dark appearance.
class ThemeModeSwitch extends StatelessWidget {
  const ThemeModeSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      tooltip: context.tr(isDark ? 'Light mode' : 'Dark mode'),
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.all(8),
      constraints: const BoxConstraints.tightFor(width: 40, height: 40),
      onPressed: () => context.read<ThemeProvider>().setMode(
        isDark ? ThemeMode.light : ThemeMode.dark,
      ),
      icon: Icon(
        isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
        size: 21,
      ),
    );
  }
}
