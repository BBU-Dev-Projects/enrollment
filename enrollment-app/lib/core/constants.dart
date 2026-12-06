class AppConstants {
  static const int pageSize = 10;
  static const bool hasApiUrlOverride = bool.hasEnvironment('API_URL');
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://127.0.0.1:8000/api',
  );

  static const String userKey = 'saved_user';
  static const String languageKey = 'display_language';
  static const String themeKey = 'theme_mode';
}
