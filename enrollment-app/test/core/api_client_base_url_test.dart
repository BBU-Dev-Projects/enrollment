import 'package:enrollment_sys_app/core/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  tearDown(() {
    ApiClient.instance.resetBaseUrl();
  });

  test('uses the first local port that answers the API ping', () async {
    final requested = <Uri>[];
    await http.runWithClient(
      () async {
        await ApiClient.instance.resolveBaseUrl(
          candidates: const [
            'http://127.0.0.1:8000/api',
            'http://127.0.0.1:8001/api',
          ],
        );
        expect(ApiClient.instance.baseUrl, 'http://127.0.0.1:8001/api');
      },
      () => MockClient((request) async {
        requested.add(request.url);
        if (request.url.port == 8001) {
          return http.Response('{"message":"API is running"}', 200);
        }
        return http.Response('{"message":"Not found"}', 404);
      }),
    );

    expect(requested, [
      Uri.parse('http://127.0.0.1:8000/api/ping'),
      Uri.parse('http://127.0.0.1:8001/api/ping'),
    ]);
  });

  test('keeps the default when no local API answers', () async {
    await http.runWithClient(() async {
      await ApiClient.instance.resolveBaseUrl(
        candidates: const ['http://127.0.0.1:8000/api'],
      );
      expect(ApiClient.instance.baseUrl, 'http://127.0.0.1:8000/api');
    }, () => MockClient((_) async => http.Response('', 503)));
  });
}
