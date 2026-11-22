class AppConstants {
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://127.0.0.1:8001/api',
  );

  static const String userKey = 'saved_user';
}
