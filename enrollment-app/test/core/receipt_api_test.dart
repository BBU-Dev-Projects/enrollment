import 'package:enrollment_sys_app/core/api_client.dart';
import 'package:enrollment_sys_app/core/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiClient.instance.onUnauthorized = null;
  });

  tearDown(() async {
    ApiClient.instance.onUnauthorized = null;
    await ApiClient.instance.setToken(null);
  });

  test('receipt download uses the API and sends the session token', () async {
    await ApiClient.instance.setToken('test-session');
    await http.runWithClient(
      () async {
        expect(await ApiClient.instance.getReceipt(42), [1, 2, 3]);
      },
      () => MockClient((request) async {
        expect(request.url.path, '/api/payments/42/receipt');
        expect(request.headers['Authorization'], 'Bearer test-session');
        return http.Response.bytes([1, 2, 3], 200);
      }),
    );
  });

  test(
    'expired receipt session triggers sign out and returns an error',
    () async {
      await ApiClient.instance.setToken('expired-session');
      var signedOut = false;
      ApiClient.instance.onUnauthorized = () => signedOut = true;
      await http.runWithClient(() async {
        await expectLater(
          ApiClient.instance.getReceipt(42),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'status', 401),
          ),
        );
        expect(signedOut, isTrue);
      }, () => MockClient((_) async => http.Response('{}', 401)));
    },
  );

  test('a missing receipt reports an error without signing out', () async {
    var signedOut = false;
    ApiClient.instance.onUnauthorized = () => signedOut = true;
    await http.runWithClient(() async {
      await expectLater(
        ApiClient.instance.getReceipt(42),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 404)),
      );
      expect(signedOut, isFalse);
    }, () => MockClient((_) async => http.Response('{}', 404)));
  });
}
