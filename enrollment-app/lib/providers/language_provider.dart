import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';

/// The app's display language. Khmer is the default; a choice is remembered.
class LanguageProvider extends ChangeNotifier {
  static const khmer = Locale('km');
  static const english = Locale('en');
  static const supportedLocales = [khmer, english];

  Locale _locale = khmer;
  bool _chosen = false;

  Locale get locale => _locale;
  bool get isKhmer => _locale.languageCode == khmer.languageCode;

  /// Applies the saved choice unless the user already switched this session.
  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(AppConstants.languageKey);
    if (_chosen || code == null || code == _locale.languageCode) return;
    if (!supportedLocales.any((l) => l.languageCode == code)) return;
    _locale = Locale(code);
    notifyListeners();
  }

  Future<void> setLanguage(String code) async {
    if (!supportedLocales.any((l) => l.languageCode == code)) return;
    _chosen = true;
    if (code == _locale.languageCode) return;
    _locale = Locale(code);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.languageKey, code);
  }
}
