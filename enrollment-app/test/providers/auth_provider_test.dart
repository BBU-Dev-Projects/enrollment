import 'dart:convert';

import 'package:enrollment_sys_app/core/api_client.dart';
import 'package:enrollment_sys_app/core/local_storage.dart';
import 'package:enrollment_sys_app/providers/auth_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'saved_user': jsonEncode({
        'id': 1,
        'name': 'Admin',
        'email': 'admin@example.test',
        'phone': null,
        'role': 'admin',
        'is_active': true,
        'profile_image_url': null,
      }),
      'auth_token': 'saved-token',
    });
    ApiClient.instance.onUnauthorized = null;
  });

  tearDown(() async {
    ApiClient.instance.onUnauthorized = null;
    await ApiClient.instance.setToken(null);
  });

  test('launch clears a saved session so login is always first', () async {
    final provider = AuthProvider();
    addTearDown(provider.dispose);

    await provider.restore();

    expect(provider.isInitialized, isTrue);
    expect(provider.user, isNull);
    expect(provider.isLoggedIn, isFalse);
    expect(await LocalStorage.loadUser(), isNull);
    expect(ApiClient.instance.hasToken, isFalse);
  });
}
