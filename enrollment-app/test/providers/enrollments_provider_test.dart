import 'dart:async';

import 'package:enrollment_sys_app/providers/enrollments_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  for (final oldRequestFails in [false, true]) {
    test(
      'latest enrollment refresh wins when an older request ${oldRequestFails ? 'fails' : 'finishes'} late',
      () async {
        final first = Completer<http.Response>();
        final second = Completer<http.Response>();
        var count = 0;
        await http.runWithClient(
          () async {
            final provider = EnrollmentsProvider();
            addTearDown(provider.dispose);
            final older = provider.load();
            final newer = provider.load(reset: true);
            second.complete(
              http.Response('{"data":[{"id":2,"status":"approved"}]}', 200),
            );
            await newer;
            expect(provider.items.single.id, 2);
            first.complete(
              oldRequestFails
                  ? http.Response('{"message":"Old request failed"}', 503)
                  : http.Response(
                      '{"data":[{"id":1,"status":"pending"}]}',
                      200,
                    ),
            );
            await older;
            expect(provider.items.single.id, 2);
            expect(provider.error, isNull);
            expect(provider.isLoading, isFalse);
          },
          () => MockClient((_) => ++count == 1 ? first.future : second.future),
        );
      },
    );
  }
}
