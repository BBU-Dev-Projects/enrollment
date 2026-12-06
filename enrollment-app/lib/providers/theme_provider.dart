import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';

/// Light / dark / system appearance, remembered between launches.
class ThemeProvider extends ChangeNotifier {
  ThemeMode _mode = ThemeMode.system;
  bool _chosen = false;

  ThemeMode get mode => _mode;

  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(AppConstants.themeKey);
    if (_chosen || value == null) return;
    final restored = switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    if (restored == _mode) return;
    _mode = restored;
    notifyListeners();
  }

  Future<void> setMode(ThemeMode mode) async {
    _chosen = true;
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.themeKey, switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    });
  }
}
