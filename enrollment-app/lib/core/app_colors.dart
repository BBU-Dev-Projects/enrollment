import 'package:flutter/material.dart';

/// Warm stone surfaces, ink actions, and one neutral accent.
///
/// Colors resolve against the active brightness. [AppColors.apply] is called
/// by [AppTheme] and by the app root when the user changes the theme.
class AppColors {
  AppColors._();

  static Brightness _brightness = Brightness.light;

  static bool get isDark => _brightness == Brightness.dark;

  static void apply(Brightness brightness) {
    _brightness = brightness;
  }

  static Color get primary => ink;

  static Color get ink =>
      isDark ? const Color(0xFFF5F5F3) : const Color(0xFF16181C);

  /// Content placed on top of an [ink]-colored fill.
  static Color get onInk => isDark ? background : Colors.white;

  /// Content placed on top of an [error]-colored fill.
  static Color get onError => Colors.white;

  static Color get muted =>
      isDark ? const Color(0xFFA3A3A3) : const Color(0xFF6B6E74);

  static Color get background =>
      isDark ? const Color(0xFF080808) : const Color(0xFFF5F4F0);

  static Color get surface =>
      isDark ? const Color(0xFF111111) : const Color(0xFFFAF9F6);

  static Color get line =>
      isDark ? const Color(0xFF2B2B2B) : const Color(0xFFE3E0D8);

  static Color get selected =>
      isDark ? const Color(0xFF1C1C1C) : const Color(0xFFECE9E2);

  static Color get accent => ink;

  static Color get accentSoft => selected;

  static Color get success =>
      isDark ? const Color(0xFF73CE97) : const Color(0xFF1F6B4A);

  static Color get error =>
      isDark ? const Color(0xFFF04438) : const Color(0xFFB42318);

  static Color get warning =>
      isDark ? const Color(0xFFE8B464) : const Color(0xFFB26A00);
}
