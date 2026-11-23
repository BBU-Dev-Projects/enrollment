import 'dart:convert';

import 'package:enrollment_sys_app/core/app_theme.dart';
import 'package:enrollment_sys_app/models/course.dart';
import 'package:enrollment_sys_app/models/enrollment.dart';
import 'package:enrollment_sys_app/models/payment.dart';
import 'package:enrollment_sys_app/models/user.dart';
import 'package:enrollment_sys_app/models/school_resource.dart';
import 'package:enrollment_sys_app/screens/admin/manage_school_resources_screen.dart';
import 'package:enrollment_sys_app/screens/admin/school_resource_form_screen.dart';
import 'package:enrollment_sys_app/providers/admin_enrollments_provider.dart';
import 'package:enrollment_sys_app/providers/auth_provider.dart';
import 'package:enrollment_sys_app/providers/catalog_provider.dart';
import 'package:enrollment_sys_app/providers/dashboard_provider.dart';
import 'package:enrollment_sys_app/providers/enrollments_provider.dart';
import 'package:enrollment_sys_app/providers/manage_courses_provider.dart';
import 'package:enrollment_sys_app/screens/admin/admin_home_screen.dart';
import 'package:enrollment_sys_app/screens/admin/announcement_form_screen.dart';
import 'package:enrollment_sys_app/screens/admin/course_form_screen.dart';
import 'package:enrollment_sys_app/screens/admin/manage_announcements_screen.dart';
import 'package:enrollment_sys_app/screens/admin/manage_courses_screen.dart';
import 'package:enrollment_sys_app/screens/admin/manage_payments_screen.dart';
import 'package:enrollment_sys_app/screens/admin/manage_schedules_screen.dart';
import 'package:enrollment_sys_app/screens/admin/manage_users_screen.dart';
import 'package:enrollment_sys_app/screens/admin/payment_review_screen.dart';
import 'package:enrollment_sys_app/screens/admin/schedule_form_screen.dart';
import 'package:enrollment_sys_app/screens/admin/user_form_screen.dart';
import 'package:enrollment_sys_app/screens/profile/change_password_screen.dart';
import 'package:enrollment_sys_app/screens/profile/edit_profile_screen.dart';
import 'package:enrollment_sys_app/screens/student/course_detail_screen.dart';
import 'package:enrollment_sys_app/screens/student/pay_screen.dart';
import 'package:enrollment_sys_app/screens/student/payment_history_screen.dart';
import 'package:enrollment_sys_app/screens/student/student_home_screen.dart';
import 'package:enrollment_sys_app/widgets/empty_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

const _courseJson = <String, dynamic>{
  'id': 1,
  'title': 'Mobile App Development with Flutter',
  'description': 'Learn to build mobile applications.',
  'category': 'computer',
  'level': 'Intermediate',
  'fee': 400,
  'duration_months': 5,
  'schedules_count': 1,
  'schedules': [_scheduleJson],
};
const _scheduleJson = <String, dynamic>{
  'id': 1,
  'course_id': 1,
  'teacher_id': 1,
  'room_id': 1,
  'teacher_name': 'Teacher',
  'room_number': 'A101',
  'shift': 'morning',
  'days': ['Mon', 'Wed', 'Fri'],
  'start_time': '07:30',
  'end_time': '09:00',
  'max_capacity': 30,
  'seats_taken': 5,
  'seats_available': 25,
  'is_full': false,
};
const _paymentJson = <String, dynamic>{
  'id': 1,
  'enrollment_id': 1,
  'amount': 100,
  'payment_method': 'aba',
  'status': 'pending',
  'created_at': '2026-11-22',
  'enrollment': {
    'student': {'name': 'Student', 'email': 'student@example.com'},
    'course': _courseJson,
  },
};
const _enrollmentJson = <String, dynamic>{
  'id': 1,
  'status': 'approved',
  'course': _courseJson,
  'schedule': _scheduleJson,
  'student': {
    'id': 2,
    'name': 'Student',
    'email': 'student@example.com',
    'role': 'student',
  },
  'payments': [_paymentJson],
  'payment_summary': {
    'fee': 400,
    'verified': 0,
    'pending': 100,
    'remaining': 400,
    'is_fully_paid': false,
  },
};

class _Auth extends AuthProvider {
  final String role;
  _Auth(this.role);
  @override
  User get user => User(
    id: 1,
    name: role == 'student' ? 'Student' : 'Admin',
    email: '$role@example.com',
    role: role,
  );
}

http.Response _response(http.Request request, {bool empty = false}) {
  final path = request.url.path.replaceFirst('/api', '');
  Object data = switch (path) {
    '/courses/1' => _courseJson,
    '/admin/dashboard' => {
      'total_students': 12,
      'active_courses': 3,
      'enrollments': {
        'pending': 5,
        'approved': 12,
        'rejected': 2,
        'dropped': 1,
      },
      'payments': {'pending': 2, 'verified': 3, 'rejected': 1},
      'revenue_total': 1250,
      'revenue_this_month': 400,
      'recent_pending_payments': empty ? [] : [_paymentJson],
    },
    '/courses' || '/admin/courses' => empty ? [] : [_courseJson],
    '/courses/1/schedules' ||
    '/admin/schedules' => empty ? [] : [_scheduleJson],
    '/enrollments' || '/admin/enrollments' => empty ? [] : [_enrollmentJson],
    '/admin/payments' => empty ? [] : [_paymentJson],
    '/admin/users' => empty ? [] : [_enrollmentJson['student']],
    '/admin/teachers' =>
      empty
          ? []
          : [
              {
                'id': 1,
                'name': 'Teacher',
                'is_active': true,
                'email': 'teacher@example.com',
                'schedules_count': 1,
              },
            ],
    '/admin/rooms' =>
      empty
          ? []
          : [
              {
                'id': 1,
                'name': 'A101',
                'capacity': 40,
                'is_active': true,
                'schedules_count': 1,
              },
            ],
    '/announcements' || '/admin/announcements' =>
      empty
          ? []
          : [
              {
                'id': 1,
                'title': 'Enrollment update',
                'content': 'New classes are available.',
                'is_active': true,
              },
            ],
    _ => [],
  };
  return http.Response(
    jsonEncode({
      'data': data,
      'meta': {'last_page': 1, 'total': empty ? 0 : 1},
    }),
    200,
    headers: {'content-type': 'application/json'},
  );
}

Widget _app(Widget screen, {String role = 'admin'}) => MultiProvider(
  providers: [
    ChangeNotifierProvider<AuthProvider>(create: (_) => _Auth(role)),
    ChangeNotifierProvider(create: (_) => CatalogProvider()),
    ChangeNotifierProvider(create: (_) => EnrollmentsProvider()),
    ChangeNotifierProvider(create: (_) => AdminEnrollmentsProvider()),
    ChangeNotifierProvider(create: (_) => DashboardProvider()),
    ChangeNotifierProvider(create: (_) => ManageCoursesProvider()),
  ],
  child: MaterialApp(theme: AppTheme.light, home: screen),
);

void main() {
  for (final width in [320.0, 430.0]) {
    testWidgets('empty catalog and browse action fit a $width point phone', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await http.runWithClient(() async {
        await tester.pumpWidget(
          _app(const StudentHomeScreen(), role: 'student'),
        );
        await tester.pumpAndSettle();
        expect(find.text('No courses found.'), findsOneWidget);
        expect(
          tester.getCenter(find.byType(EmptyState)).dx,
          closeTo(width / 2, 1),
        );
        expect(find.text('Computer'), findsNothing);
        await tester.tap(find.byType(NavigationDestination).at(1));
        await tester.pumpAndSettle();
        expect(find.text('No enrollments yet.'), findsOneWidget);
        await tester.tap(find.widgetWithText(OutlinedButton, 'Browse courses'));
        await tester.pumpAndSettle();
        expect(find.text('No courses found.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }, () => MockClient((request) async => _response(request, empty: true)));
    });
  }

  final course = Course.fromJson(_courseJson);
  final enrollment = Enrollment.fromJson(_enrollmentJson);
  for (final width in [320.0, 430.0]) {
    testWidgets('student and administrator tabs fit a $width point phone', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await http.runWithClient(() async {
        for (final role in ['student', 'staff', 'admin']) {
          await tester.pumpWidget(
            _app(
              role == 'student'
                  ? const StudentHomeScreen()
                  : const AdminHomeScreen(),
              role: role,
            ),
          );
          await tester.pumpAndSettle();
          final count = role == 'student' ? 3 : 4;
          for (var i = 0; i < count; i++) {
            await tester.tap(find.byType(NavigationDestination).at(i));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: '$role tab $i');
            final scroll = find.byType(Scrollable).hitTestable().first;
            await tester.drag(scroll, const Offset(0, -1800));
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: '$role tab $i scrolled',
            );
          }
          await tester.pumpWidget(const SizedBox());
          await tester.pumpAndSettle();
        }
      }, () => MockClient((request) async => _response(request)));
    });
  }

  testWidgets('detail, management and form screens fit a narrow phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final screens = <Widget>[
      CourseDetailScreen(course: course),
      PayScreen(enrollment: enrollment),
      PaymentHistoryScreen(enrollment: enrollment),
      const EditProfileScreen(),
      const ChangePasswordScreen(),
      const ManageCoursesScreen(),
      const CourseFormScreen(),
      ManageSchedulesScreen(course: course),
      ScheduleFormScreen(course: course),
      for (final kind in SchoolResourceKind.values) ...[
        ManageSchoolResourcesScreen(kind: kind),
        SchoolResourceFormScreen(kind: kind),
      ],
      const ManageUsersScreen(),
      const UserFormScreen(),
      const ManageAnnouncementsScreen(),
      const AnnouncementFormScreen(),
      const ManagePaymentsScreen(),
      PaymentReviewScreen(payment: Payment.fromJson(_paymentJson)),
    ];
    await http.runWithClient(() async {
      for (final screen in screens) {
        await tester.pumpWidget(_app(screen));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '${screen.runtimeType}');
        final scrolls = find.byType(Scrollable).hitTestable();
        if (scrolls.evaluate().isNotEmpty) {
          await tester.drag(scrolls.first, const Offset(0, -1800));
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: '${screen.runtimeType} scrolled',
          );
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      }
    }, () => MockClient((request) async => _response(request)));
  });

  testWidgets('management empty and error states render without a live API', (
    tester,
  ) async {
    await http.runWithClient(() async {
      for (final screen in [
        const ManageCoursesScreen(),
        for (final kind in SchoolResourceKind.values) ...[
          ManageSchoolResourcesScreen(kind: kind),
          SchoolResourceFormScreen(kind: kind),
        ],
        const ManageUsersScreen(),
        const ManagePaymentsScreen(),
        const ManageAnnouncementsScreen(),
      ]) {
        await tester.pumpWidget(_app(screen));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        await tester.pumpWidget(const SizedBox());
      }
    }, () => MockClient((request) async => _response(request, empty: true)));
    await http.runWithClient(
      () async {
        await tester.pumpWidget(_app(const ManageCoursesScreen()));
        await tester.pumpAndSettle();
        expect(find.text('Unable to load courses.'), findsOneWidget);
        expect(find.text('Try again'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
      () => MockClient(
        (_) async =>
            http.Response('{"message":"Unable to load courses."}', 503),
      ),
    );
  });
  testWidgets('staff create a room and see it in the directory', (
    tester,
  ) async {
    final records = <Map<String, dynamic>>[];
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          _app(
            const ManageSchoolResourcesScreen(kind: SchoolResourceKind.room),
            role: 'staff',
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('No rooms yet.'), findsOneWidget);
        await tester.tap(find.text('New room'));
        await tester.pumpAndSettle();
        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'B201');
        await tester.enterText(fields.at(1), '0');
        await tester.ensureVisible(find.text('Save'));
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(find.text('Enter 1 to 500 seats'), findsOneWidget);
        expect(records, isEmpty);
        await tester.ensureVisible(fields.at(1));
        await tester.enterText(fields.at(1), '40');
        await tester.ensureVisible(find.text('Save'));
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(find.text('B201'), findsOneWidget);
        expect(find.text('40 seats'), findsOneWidget);
        expect(records.single['capacity'], 40);
        expect(tester.takeException(), isNull);
      },
      () => MockClient((request) async {
        if (request.method == 'POST') {
          final entry = jsonDecode(request.body) as Map<String, dynamic>;
          records.add({...entry, 'id': 2, 'schedules_count': 0});
          return http.Response(jsonEncode({'data': records.single}), 201);
        }
        return http.Response(jsonEncode({'data': records}), 200);
      }),
    );
  });

  testWidgets(
    'schedule selection sends resource IDs and shows booking conflicts',
    (tester) async {
      Map<String, dynamic>? submitted;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(_app(ScheduleFormScreen(course: course)));
          await tester.pumpAndSettle();
          final selects = find.byType(DropdownButtonFormField<int>);
          await tester.tap(selects.first);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Teacher').last);
          await tester.pumpAndSettle();
          await tester.ensureVisible(selects.last);
          await tester.tap(selects.last);
          await tester.pumpAndSettle();
          await tester.tap(find.text('A101 · 40 seats').last);
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Mon'));
          await tester.tap(find.text('Mon'));
          await tester.ensureVisible(find.text('Create schedule'));
          await tester.tap(find.text('Create schedule'));
          await tester.pumpAndSettle();
          expect(submitted?['teacher_id'], 1);
          expect(submitted?['room_id'], 1);
          expect(submitted?.containsKey('teacher_name'), isFalse);
          await tester.ensureVisible(
            find.text('This room is already booked at that time.'),
          );
          expect(
            find.text('This room is already booked at that time.'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
        () => MockClient((request) async {
          if (request.method == 'POST') {
            submitted = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              '{"message":"This room is already booked at that time."}',
              409,
            );
          }
          return _response(request);
        }),
      );
    },
  );

  testWidgets('a teacher can be added directly from the schedule form', (
    tester,
  ) async {
    final teachers = <Map<String, dynamic>>[];
    await http.runWithClient(
      () async {
        await tester.pumpWidget(_app(ScheduleFormScreen(course: course)));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Add teacher'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField).first, 'New teacher');
        await tester.ensureVisible(find.text('Save'));
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(find.byType(ScheduleFormScreen), findsOneWidget);
        expect(
          tester
              .widget<DropdownButtonFormField<int>>(
                find.byType(DropdownButtonFormField<int>).first,
              )
              .initialValue,
          3,
        );
        expect(find.text('New teacher'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
      () => MockClient((request) async {
        if (request.url.path.endsWith('/teachers')) {
          if (request.method == 'POST') {
            teachers.add({
              ...jsonDecode(request.body) as Map<String, dynamic>,
              'id': 3,
            });
            return http.Response(jsonEncode({'data': teachers.single}), 201);
          }
          return http.Response(jsonEncode({'data': teachers}), 200);
        }
        return _response(request);
      }),
    );
  });
  for (final action in ['Pay now', 'View enrollments']) {
    testWidgets(
      'new enrollment continues through $action to the enrollment list',
      (tester) async {
        tester.view.physicalSize = const Size(430, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var created = false;
        final pending = <String, dynamic>{
          ..._enrollmentJson,
          'status': 'pending',
          'payments': [],
          'payment_summary': {
            'fee': 400,
            'verified': 0,
            'pending': 0,
            'remaining': 400,
            'is_fully_paid': false,
          },
        };
        await http.runWithClient(
          () async {
            await tester.pumpWidget(
              _app(const StudentHomeScreen(), role: 'student'),
            );
            await tester.pumpAndSettle();
            await tester.ensureVisible(
              find.text(_courseJson['title'] as String),
            );
            await tester.tap(find.text(_courseJson['title'] as String));
            await tester.pumpAndSettle();
            await tester.ensureVisible(find.text('Enroll now'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Enroll now'));
            await tester.pumpAndSettle();
            await tester.tap(find.widgetWithText(FilledButton, 'Enroll'));
            await tester.pumpAndSettle();
            expect(created, isTrue);
            expect(find.text('Enrollment submitted'), findsOneWidget);
            await tester.tap(find.text(action));
            await tester.pumpAndSettle();
            if (action == 'Pay now') {
              expect(find.byType(PayScreen), findsOneWidget);
              await tester.pageBack();
              await tester.pumpAndSettle();
            }
            expect(
              tester
                  .widget<NavigationBar>(find.byType(NavigationBar))
                  .selectedIndex,
              1,
            );
            expect(find.text('Payment needed'), findsOneWidget);
            expect(find.text('Make payment'), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
          () => MockClient((request) async {
            if (request.url.path.endsWith('/enrollments')) {
              if (request.method == 'POST') {
                expect((jsonDecode(request.body) as Map)['schedule_id'], 1);
                created = true;
                return http.Response(jsonEncode({'data': pending}), 201);
              }
              return http.Response(
                jsonEncode({
                  'data': created ? [pending] : [],
                }),
                200,
              );
            }
            return _response(request);
          }),
        );
      },
    );
  }
}
