import 'dart:async';
import 'dart:convert';

import 'package:enrollment_sys_app/providers/admin_enrollments_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _page(int page, {int lastPage = 2, String status = 'pending'}) =>
    http.Response(
      jsonEncode({
        'data': [
          {'id': page, 'status': status},
        ],
        'meta': {'last_page': lastPage},
      }),
      200,
    );

void main() {
  test('API pages replace records and filters restart at page one', () async {
    final requests = <Uri>[];
    await http.runWithClient(
      () async {
        final provider = AdminEnrollmentsProvider();
        addTearDown(provider.dispose);
        await provider.load();
        await provider.load(page: 2);
        expect(provider.items.map((item) => item.id), [2]);
        expect(provider.page, 2);
        await provider.setSearch('Dara');
        expect(provider.page, 1);
        expect(requests.last.queryParameters['search'], 'Dara');
        expect(requests.last.queryParameters['per_page'], '10');
        await provider.setStatus('approved');
        expect(requests.last.queryParameters['page'], '1');
        expect(requests.last.queryParameters['status'], 'approved');
      },
      () => MockClient((request) async {
        requests.add(request.url);
        return _page(int.parse(request.url.queryParameters['page']!));
      }),
    );
  });

  test('a late page response cannot overwrite a newer filter', () async {
    final slow = Completer<http.Response>();
    await http.runWithClient(
      () async {
        final provider = AdminEnrollmentsProvider();
        addTearDown(provider.dispose);
        final old = provider.load(page: 2);
        await Future<void>.delayed(Duration.zero);
        await provider.setStatus('approved');
        slow.complete(_page(2));
        await old;
        expect(provider.page, 1);
        expect(provider.items.single.status, 'approved');
        expect(provider.isLoading, isFalse);
      },
      () => MockClient((request) async {
        if (request.url.queryParameters['page'] == '2') return slow.future;
        return _page(1, status: 'approved');
      }),
    );
  });

  test('a failed page retains records and can be retried', () async {
    var fail = true;
    await http.runWithClient(
      () async {
        final provider = AdminEnrollmentsProvider();
        addTearDown(provider.dispose);
        await provider.load();
        await provider.load(page: 2);
        expect(provider.page, 1);
        expect(provider.items.single.id, 1);
        expect(provider.error, isNotNull);
        fail = false;
        await provider.load(page: provider.requestedPage);
        expect(provider.items.single.id, 2);
        expect(provider.error, isNull);
      },
      () => MockClient((request) async {
        final page = int.parse(request.url.queryParameters['page']!);
        return page == 2 && fail
            ? http.Response('{"message":"Try again"}', 503)
            : _page(page);
      }),
    );
  });

  test('a removed final page falls back to the last available page', () async {
    final requested = <int>[];
    await http.runWithClient(
      () async {
        final provider = AdminEnrollmentsProvider();
        addTearDown(provider.dispose);
        await provider.load(page: 2);
        expect(requested, [2, 1]);
        expect(provider.page, 1);
        expect(provider.items.single.id, 1);
      },
      () => MockClient((request) async {
        final page = int.parse(request.url.queryParameters['page']!);
        requested.add(page);
        return _page(page, lastPage: 1);
      }),
    );
  });
}
