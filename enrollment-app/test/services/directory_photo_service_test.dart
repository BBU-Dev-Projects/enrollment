import 'dart:convert';
import 'dart:typed_data';

import 'package:enrollment_sys_app/core/api_client.dart';
import 'package:enrollment_sys_app/models/school_resource.dart';
import 'package:enrollment_sys_app/services/school_resource_service.dart';
import 'package:enrollment_sys_app/services/user_manage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final bytes = Uint8List.fromList([137, 80, 78, 71, 1, 2, 3]);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ApiClient.instance.setToken('test-session');
  });

  tearDown(() => ApiClient.instance.setToken(null));

  for (final directory in ['users', 'teachers']) {
    for (final editing in [false, true]) {
      test(
        '$directory ${editing ? 'update' : 'create'} sends photo bytes with authentication',
        () async {
          final image = XFile.fromData(
            bytes,
            path: 'portrait.png',
            name: 'portrait.png',
          );
          await http.runWithClient(
            () async {
              if (directory == 'users') {
                final service = UserManageService();
                if (editing) {
                  await service.update(
                    id: 7,
                    name: 'Sok Dara',
                    email: 'dara@gmail.com',
                    phone: '',
                    role: 'student',
                    isActive: false,
                    image: image,
                  );
                } else {
                  await service.create(
                    name: 'Sok Dara',
                    email: 'dara@gmail.com',
                    phone: '',
                    role: 'student',
                    isActive: false,
                    password: 'password',
                    passwordConfirmation: 'password',
                    image: image,
                  );
                }
              } else {
                final teacher = await SchoolResourceService().save(
                  SchoolResourceKind.teacher,
                  {'name': 'Sok Dara', 'is_active': true, 'email': null},
                  id: editing ? 7 : null,
                  image: image,
                );
                expect(
                  teacher.profileImageUrl,
                  'https://example.com/portrait.png',
                );
              }
            },
            () => MockClient((request) async {
              expect(request.method, 'POST');
              expect(
                request.url.path,
                '/api/admin/$directory${editing ? '/7' : ''}',
              );
              expect(request.headers['Authorization'], 'Bearer test-session');
              expect(
                request.headers['content-type'],
                startsWith('multipart/form-data;'),
              );
              final body = latin1.decode(request.bodyBytes);
              expect(body, contains('name="image"; filename="portrait.png"'));
              expect(body, contains(latin1.decode(bytes)));
              expect(body, contains('Sok Dara'));
              if (directory == 'teachers') {
                expect(body, contains('name="is_active"\r\n\r\n1'));
              } else {
                expect(body, contains('name="is_active"\r\n\r\n0'));
              }
              return http.Response(
                jsonEncode({
                  'data': {
                    'id': 7,
                    'name': 'Sok Dara',
                    'email': 'dara@gmail.com',
                    'role': 'student',
                    'is_active': true,
                    'profile_image_url': 'https://example.com/portrait.png',
                  },
                }),
                200,
              );
            }),
          );
        },
      );
    }

    test(
      '$directory photo removal sends a removal flag without a file',
      () async {
        await http.runWithClient(
          () async {
            if (directory == 'users') {
              await UserManageService().update(
                id: 7,
                name: 'Sok Dara',
                email: 'dara@gmail.com',
                phone: '',
                role: 'student',
                removeImage: true,
              );
            } else {
              await SchoolResourceService().save(
                SchoolResourceKind.teacher,
                {'name': 'Sok Dara'},
                id: 7,
                removeImage: true,
              );
            }
          },
          () => MockClient((request) async {
            expect(request.url.path, '/api/admin/$directory/7');
            final body = latin1.decode(request.bodyBytes);
            expect(body, contains('name="remove_image"\r\n\r\n1'));
            expect(body, isNot(contains('filename=')));
            return http.Response(
              '{"data":{"id":7,"name":"Sok Dara","email":"dara@gmail.com","role":"student"}}',
              200,
            );
          }),
        );
      },
    );
  }
}
