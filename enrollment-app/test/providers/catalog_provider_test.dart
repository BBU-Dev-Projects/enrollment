import 'dart:convert';

import 'package:enrollment_sys_app/providers/catalog_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'categories follow courses and remain available while filtering',
    () async {
      var courses = [
        {'id': 1, 'title': 'Computer basics', 'category': 'computer'},
        {'id': 2, 'title': 'English basics', 'category': 'english'},
      ];
      await http.runWithClient(
        () async {
          final provider = CatalogProvider();
          addTearDown(provider.dispose);
          await provider.refresh();
          expect(provider.categories, ['computer', 'english']);

          await provider.setCategory('computer');
          expect(provider.courses.single.category, 'computer');
          expect(provider.categories, ['computer', 'english']);

          await provider.setSearch('missing');
          expect(provider.courses, isEmpty);
          expect(provider.categories, ['computer', 'english']);

          await provider.setSearch('');
          courses = [courses.last];
          await provider.refresh();
          expect(provider.categories, ['english']);
          expect(provider.category, isNull);
          expect(provider.courses.single.category, 'english');

          courses = [];
          await provider.refresh();
          expect(provider.categories, isEmpty);
          expect(provider.courses, isEmpty);
          expect(provider.error, isNull);
        },
        () => MockClient((request) async {
          final query = request.url.queryParameters;
          final data = request.url.path.endsWith('/announcements')
              ? []
              : courses.where((course) {
                  return (query['category'] == null ||
                          course['category'] == query['category']) &&
                      (query['search'] == null ||
                          (course['title'] as String).contains(
                            query['search']!,
                          ));
                }).toList();
          return http.Response(jsonEncode({'data': data}), 200);
        }),
      );
    },
  );
}
