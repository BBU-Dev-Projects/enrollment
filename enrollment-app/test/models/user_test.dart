import 'package:enrollment_sys_app/models/user.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (role, canManage, isAdmin, isTeacher) in const [
    ('admin', true, true, false),
    ('teacher', true, false, true),
    ('student', false, false, false),
  ]) {
    test('$role has the expected management access and survives storage', () {
      final user = User.fromJson({
        'id': 1,
        'name': 'Account',
        'email': 'account@example.test',
        'role': role,
      });

      expect(user.canManageSchool, canManage);
      expect(user.isAdmin, isAdmin);
      expect(user.isTeacher, isTeacher);
      expect(User.fromJson(user.toJson()).role, role);
    });
  }

  test('a cached staff account becomes a teacher without losing access', () {
    final user = User.fromJson({
      'id': 7,
      'name': 'Existing account',
      'email': 'account@example.test',
      'role': 'staff',
    });

    expect(user.id, 7);
    expect(user.role, 'teacher');
    expect(user.canManageSchool, isTrue);
    expect(user.toJson()['role'], 'teacher');
  });
}
