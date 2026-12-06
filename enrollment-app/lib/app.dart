import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/app_colors.dart';
import 'core/app_localizations.dart';
import 'core/app_theme.dart';
import 'providers/language_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/auth_gate.dart';

class EnrollmentApp extends StatelessWidget {
  const EnrollmentApp({super.key});

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LanguageProvider>();
    final theme = context.watch<ThemeProvider>();
    final platformBrightness =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    final brightness = switch (theme.mode) {
      ThemeMode.dark => Brightness.dark,
      ThemeMode.light => Brightness.light,
      ThemeMode.system => platformBrightness,
    };
    AppColors.apply(brightness);

    return MaterialApp(
      onGenerateTitle: (context) => context.tr('Computer Center'),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: theme.mode,
      locale: language.locale,
      builder: (context, child) {
        AppColors.apply(Theme.of(context).brightness);
        return child ?? const SizedBox.shrink();
      },
      supportedLocales: LanguageProvider.supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const AuthGate(),
    );
  }
}
