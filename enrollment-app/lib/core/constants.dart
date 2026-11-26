class AppConstants {
  static const int pageSize = 10;
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://127.0.0.1:8001/api',
  );

  static const String userKey = 'saved_user';
  static const String languageKey = 'display_language';
}
