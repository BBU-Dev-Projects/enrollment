import 'package:enrollment_sys_app/screens/auth/login_screen.dart';
import 'package:enrollment_sys_app/screens/auth/register_screen.dart';
import 'dart:convert';

import 'package:enrollment_sys_app/core/app_theme.dart';
import 'package:enrollment_sys_app/core/app_colors.dart';
import 'package:enrollment_sys_app/screens/admin/admin_enrollments_tab.dart';
import 'package:enrollment_sys_app/widgets/empty_state.dart';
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
import 'package:enrollment_sys_app/screens/admin/course_content_screen.dart';
import 'package:enrollment_sys_app/screens/admin/course_form_screen.dart';
import 'package:enrollment_sys_app/screens/admin/manage_announcements_screen.dart';
import 'package:enrollment_sys_app/screens/admin/manage_courses_screen.dart';
import 'package:enrollment_sys_app/screens/admin/manage_payments_screen.dart';
import 'package:enrollment_sys_app/screens/admin/manage_schedules_screen.dart';
import 'package:enrollment_sys_app/screens/admin/manage_users_screen.dart';
import 'package:enrollment_sys_app/screens/admin/manage_categories_screen.dart';
import 'package:enrollment_sys_app/screens/admin/payment_review_screen.dart';
import 'package:enrollment_sys_app/screens/admin/schedule_form_screen.dart';
import 'package:enrollment_sys_app/screens/admin/user_form_screen.dart';
import 'package:enrollment_sys_app/screens/profile/change_password_screen.dart';
import 'package:enrollment_sys_app/screens/profile/edit_profile_screen.dart';
import 'package:enrollment_sys_app/screens/student/course_detail_screen.dart';
import 'package:enrollment_sys_app/screens/student/course_materials_screen.dart';
import 'package:enrollment_sys_app/screens/student/announcements_screen.dart';
import 'package:enrollment_sys_app/screens/student/announcement_detail_screen.dart';
import 'package:enrollment_sys_app/models/announcement.dart';
import 'package:enrollment_sys_app/models/managed_announcement.dart';
import 'package:enrollment_sys_app/screens/student/pay_screen.dart';
import 'package:enrollment_sys_app/screens/student/payway_checkout_screen.dart';
import 'package:enrollment_sys_app/models/payway_session.dart';
import 'package:enrollment_sys_app/screens/student/payment_history_screen.dart';
import 'package:enrollment_sys_app/screens/student/student_home_screen.dart';
import 'package:enrollment_sys_app/screens/student/my_enrollments_tab.dart';
import 'package:enrollment_sys_app/screens/student/profile_tab.dart';
import 'package:enrollment_sys_app/widgets/user_avatar.dart';
import 'package:enrollment_sys_app/widgets/category_chip.dart';
import 'package:enrollment_sys_app/widgets/enrollment_illustration.dart';
import 'package:enrollment_sys_app/widgets/enrollment_note.dart';
import 'package:enrollment_sys_app/widgets/option_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
const _lessonsJson = <Map<String, dynamic>>[
  {
    'id': 1,
    'position': 1,
    'title': 'Week 1: Flutter setup and your first widget tree',
    'summary': 'Install the SDK, run the counter app, and read its code.',
    'materials': [
      {
        'id': 1,
        'type': 'file',
        'title': 'Setup guide with screenshots for Windows and macOS',
        'extension': 'pdf',
        'size': 1048576,
        'download_url': 'https://example.com/materials/1',
      },
      {
        'id': 2,
        'type': 'link',
        'title': 'Lesson recording',
        'link_host': 'youtube.com',
        'url': 'https://youtube.com/watch?v=1',
      },
    ],
  },
  {'id': 2, 'position': 2, 'title': 'Week 2: Layouts', 'materials': []},
];
const _contentJson = <String, dynamic>{
  'included_items': [
    'Practical sessions with guided projects and individual feedback',
    'សៀវភៅសិក្សា និងឯកសារសម្រាប់អនុវត្ត',
  ],
  'learning_outcomes': [
    'Build and publish a mobile app for Android and iOS',
    'Manage state with Provider',
  ],
  'preview_video_url': 'https://youtube.com/watch?v=preview',
  'has_certificate': true,
  'lessons_count': 2,
  'materials_count': 2,
  'lessons': _lessonsJson,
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
  'start_date': '2026-12-01',
  'end_date': '2027-03-01',
  'is_active': true,
  'status': 'upcoming',
  'can_enroll': true,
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
    '/courses/1' => {..._courseJson, ..._contentJson},
    '/courses/1/materials' ||
    '/admin/courses/1/lessons' => empty ? [] : _lessonsJson,
    '/payments/options' => {'cash': true, 'aba_payway': false},
    '/announcements/1' => {
      'id': 1,
      'title': 'Enrollment update',
      'content': 'New classes are available.',
      'created_at': '2026-11-24 08:00:00',
    },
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
    '/categories' =>
      empty
          ? []
          : [
              {
                'id': 1,
                'name': 'Computer',
                'slug': 'computer',
                'courses_count': 1,
              },
              {
                'id': 2,
                'name': 'English',
                'slug': 'english',
                'courses_count': 0,
              },
            ],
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

Widget _app(Widget screen, {String role = 'admin', Locale? locale}) =>
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(create: (_) => _Auth(role)),
        ChangeNotifierProvider(create: (_) => CatalogProvider()),
        ChangeNotifierProvider(create: (_) => EnrollmentsProvider()),
        ChangeNotifierProvider(create: (_) => AdminEnrollmentsProvider()),
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
        ChangeNotifierProvider(create: (_) => ManageCoursesProvider()),
      ],
      child: Builder(
        builder: (context) => MaterialApp(
          theme: AppTheme.light,
          locale: locale ?? const Locale('en'),
          supportedLocales: const [Locale('en'), Locale('km')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: screen,
        ),
      ),
    );

Map<String, dynamic> _record(Map<String, dynamic> source, int id) => {
  ...source,
  'id': id,
  if (source.containsKey('title')) 'title': 'Record $id',
  if (source.containsKey('name')) 'name': 'Record $id',
  if (source.containsKey('amount')) 'amount': id,
  if (source.containsKey('teacher_name')) 'teacher_name': 'Record $id',
  if (source['course'] is Map)
    'course': {...source['course'] as Map, 'title': 'Record $id'},
  if (source['enrollment'] is Map)
    'enrollment': {
      ...source['enrollment'] as Map,
      'course': {..._courseJson, 'title': 'Record $id'},
    },
};

http.Response _manyResponse(http.Request request) {
  final base = jsonDecode(_response(request).body) as Map<String, dynamic>;
  final data = base['data'];
  if (data is List && data.isNotEmpty) {
    final records = List.generate(
      11,
      (i) => _record(data.first as Map<String, dynamic>, i + 1),
    );
    final serverPaged = request.url.queryParameters.containsKey('page');
    final page = int.tryParse(request.url.queryParameters['page'] ?? '') ?? 1;
    base['data'] = serverPaged
        ? records.skip((page - 1) * 10).take(10).toList()
        : records;
    base['meta'] = {'last_page': serverPaged ? 2 : 1, 'total': 11};
  } else if (data is Map && request.url.path.endsWith('/courses/1')) {
    base['data'] = {
      ...data,
      'schedules': List.generate(11, (i) => _record(_scheduleJson, i + 1)),
    };
  }
  return http.Response(
    jsonEncode(base),
    200,
    headers: {'content-type': 'application/json'},
  );
}

List<Widget> _responsiveScreens() {
  final course = Course.fromJson(_courseJson);
  final enrollment = Enrollment.fromJson(_enrollmentJson);
  return <Widget>[
    const LoginScreen(),
    const RegisterScreen(),
    CourseDetailScreen(course: course),
    CourseMaterialsScreen(course: course),
    CourseContentScreen(
      course: Course.fromJson({..._courseJson, ..._contentJson}),
    ),
    PayScreen(enrollment: enrollment),
    const PayWayCheckoutScreen(
      session: PayWaySession(
        payment: Payment(
          id: 1,
          enrollmentId: 1,
          amount: 100,
          method: 'aba_payway',
          status: 'pending',
          gatewayTransactionId: 'ABC12345678901234567',
        ),
        checkoutUrl: 'https://checkout-sandbox.payway.com.kh/checkout/test',
      ),
    ),
    PaymentHistoryScreen(enrollment: enrollment),
    const EditProfileScreen(),
    const ChangePasswordScreen(),
    const ManageCoursesScreen(),
    const CourseFormScreen(),
    const ManageCategoriesScreen(),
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
    const AnnouncementsScreen(),
    const AnnouncementDetailScreen(
      announcement: Announcement(
        id: 1,
        title: 'Enrollment update',
        content: 'New classes are available.',
      ),
    ),
    const ManagePaymentsScreen(),
    PaymentReviewScreen(payment: Payment.fromJson(_paymentJson)),
  ];
}

void main() {
  for (final status in ['pending', 'approved', 'rejected', 'dropped']) {
    for (final role in ['student', 'admin']) {
      testWidgets('$role enrollment actions match $status status', (
        tester,
      ) async {
        await http.runWithClient(
          () async {
            await tester.pumpWidget(
              _app(
                Scaffold(
                  body: role == 'student'
                      ? const MyEnrollmentsTab()
                      : const AdminEnrollmentsTab(),
                ),
                role: role,
              ),
            );
            await tester.pumpAndSettle();
            if (role == 'admin') {
              await tester
                  .element(find.byType(AdminEnrollmentsTab))
                  .read<AdminEnrollmentsProvider>()
                  .setStatus(null);
              await tester.pumpAndSettle();
            }
            if (role == 'student') {
              expect(
                find.widgetWithText(OutlinedButton, 'Cancel'),
                status == 'pending' ? findsOneWidget : findsNothing,
              );
              expect(
                find.widgetWithText(FilledButton, 'Make payment'),
                status == 'pending' ? findsOneWidget : findsNothing,
              );
              expect(
                find.widgetWithText(FilledButton, 'Class materials'),
                status == 'approved' ? findsOneWidget : findsNothing,
              );
              expect(
                find.widgetWithText(OutlinedButton, 'Payment history'),
                status == 'approved' ? findsOneWidget : findsNothing,
              );
            } else {
              expect(
                find.widgetWithText(OutlinedButton, 'Reject'),
                status == 'pending' ? findsOneWidget : findsNothing,
              );
              expect(
                find.widgetWithText(FilledButton, 'Approve'),
                findsNothing,
              );
            }
            expect(tester.takeException(), isNull);
          },
          () => MockClient(
            (request) async => http.Response(
              jsonEncode({
                'data': [
                  {
                    ..._enrollmentJson,
                    'status': status,
                    'payment_summary': {
                      'fee': 400,
                      'verified': status == 'approved' ? 400 : 0,
                      'pending': 0,
                      'remaining': status == 'approved' ? 0 : 400,
                      'is_fully_paid': status == 'approved',
                    },
                    'payments': [
                      if (status == 'approved')
                        {
                          'id': 1,
                          'enrollment_id': 1,
                          'payment_method': 'cash',
                          'amount': 400,
                          'status': 'verified',
                        },
                    ],
                  },
                ],
                'meta': {'last_page': 1, 'total': 1},
              }),
              200,
              headers: {'content-type': 'application/json'},
            ),
          ),
        );
      });
    }
  }

  testWidgets(
    'approved free enrollment offers class materials without payments',
    (tester) async {
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            _app(const Scaffold(body: MyEnrollmentsTab()), role: 'student'),
          );
          await tester.pumpAndSettle();
          expect(
            find.widgetWithText(FilledButton, 'Class materials'),
            findsOneWidget,
          );
          expect(
            find.widgetWithText(FilledButton, 'Make payment'),
            findsNothing,
          );
          expect(find.widgetWithText(OutlinedButton, 'Cancel'), findsNothing);
          expect(
            find.widgetWithText(OutlinedButton, 'Payment history'),
            findsNothing,
          );
          expect(tester.takeException(), isNull);
        },
        () => MockClient(
          (request) async => http.Response(
            jsonEncode({
              'data': [
                {
                  ..._enrollmentJson,
                  'status': 'approved',
                  'course': {..._courseJson, 'fee': 0},
                  'payments': [],
                  'payment_summary': {
                    'fee': 0,
                    'verified': 0,
                    'pending': 0,
                    'remaining': 0,
                    'is_fully_paid': true,
                  },
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          ),
        ),
      );
    },
  );

  for (final width in [320.0, 430.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'enrollment actions stay aligned after cancelling cash at $width and $scale',
        (tester) async {
          tester.view.physicalSize = Size(width, 932);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          var cancelled = false;
          await http.runWithClient(
            () async {
              await tester.pumpWidget(
                _app(
                  const Scaffold(body: MyEnrollmentsTab()),
                  role: 'student',
                  locale: const Locale('km'),
                ),
              );
              await tester.pumpAndSettle();
              expect(find.byIcon(Icons.payments_rounded), findsNothing);
              cancelled = true;
              await tester
                  .element(find.byType(MyEnrollmentsTab))
                  .read<EnrollmentsProvider>()
                  .load();
              await tester.pumpAndSettle();
              final pay = find.ancestor(
                of: find.byIcon(Icons.payments_rounded),
                matching: find.byType(FilledButton),
              );
              final history = find.ancestor(
                of: find.byIcon(Icons.receipt_long_outlined),
                matching: find.byType(OutlinedButton),
              );
              final cancel = find.ancestor(
                of: find.byIcon(Icons.cancel_outlined),
                matching: find.byType(OutlinedButton),
              );
              await tester.ensureVisible(cancel);
              await tester.pumpAndSettle();
              final payBounds = tester.getRect(pay);
              final historyBounds = tester.getRect(history);
              final cancelBounds = tester.getRect(cancel);
              expect(payBounds.left, closeTo(historyBounds.left, 1));
              expect(payBounds.right, closeTo(cancelBounds.right, 1));
              expect(payBounds.bottom, lessThan(historyBounds.top));
              expect(historyBounds.top, closeTo(cancelBounds.top, 1));
              expect(historyBounds.size, cancelBounds.size);
              if (scale == 1) {
                expect(historyBounds.height, lessThanOrEqualTo(52));
              }
              expect(tester.takeException(), isNull);
            },
            () => MockClient(
              (request) async => http.Response(
                jsonEncode({
                  'data': [
                    {
                      ..._enrollmentJson,
                      'status': 'pending',
                      'payment_summary': {
                        'fee': 400,
                        'verified': 0,
                        'pending': cancelled ? 0 : 400,
                        'remaining': 400,
                        'is_fully_paid': false,
                      },
                      'payments': [
                        {
                          'id': 5,
                          'enrollment_id': 1,
                          'amount': 400,
                          'payment_method': 'cash',
                          'status': cancelled ? 'cancelled' : 'pending',
                        },
                      ],
                    },
                  ],
                }),
                200,
                headers: {'content-type': 'application/json'},
              ),
            ),
          );
        },
      );
    }
  }

  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final language in ['en', 'km']) {
    testWidgets('enrollment notes truncate and open in full in $language', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final note = List.filled(
        20,
        language == 'en'
            ? 'Please contact the school to confirm the requested class and dates.'
            : 'សូមទាក់ទងសាលាដើម្បីបញ្ជាក់ថ្នាក់ និងកាលបរិច្ឆេទដែលបានស្នើសុំ។',
      ).join(' ');
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            _app(
              const Scaffold(body: AdminEnrollmentsTab()),
              locale: Locale(language),
            ),
          );
          await tester.pumpAndSettle();
          await tester
              .element(find.byType(AdminEnrollmentsTab))
              .read<AdminEnrollmentsProvider>()
              .setStatus(null);
          await tester.pumpAndSettle();
          expect(find.text('Walkthrough Teacher'), findsOneWidget);
          expect(
            find.text(language == 'en' ? 'Every day' : 'រៀងរាល់ថ្ងៃ'),
            findsOneWidget,
          );
          final preview = find
              .descendant(
                of: find.byType(EnrollmentNote),
                matching: find.byType(Text),
              )
              .first;
          expect(
            tester.renderObject<RenderParagraph>(preview).didExceedMaxLines,
            isTrue,
          );
          final more = find.widgetWithText(
            TextButton,
            language == 'en' ? 'Read more' : 'អានបន្ថែម',
          );
          await tester.ensureVisible(more);
          await tester.pumpAndSettle();
          await tester.tap(more);
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(
            tester.widget<SelectableText>(find.byType(SelectableText)).data,
            note,
          );
          final close = find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextButton),
          );
          await tester.tap(close);
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsNothing);
          expect(tester.takeException(), isNull);
        },
        () => MockClient((request) async {
          if (request.url.path.endsWith('/admin/enrollments')) {
            return http.Response(
              jsonEncode({
                'data': [
                  {
                    ..._enrollmentJson,
                    'status': 'rejected',
                    'enrolled_date': '2026-11-25',
                    'remarks': note,
                    'schedule': {
                      ..._scheduleJson,
                      'teacher_name': 'Walkthrough Teacher',
                      'days': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
                    },
                  },
                ],
                'meta': {'last_page': 1},
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          return _response(request);
        }),
      );
    });
  }
  for (final size in const [Size(320, 740), Size(844, 390)]) {
    testWidgets('home tabs support large Khmer text at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await http.runWithClient(() async {
        for (final role in ['student', 'teacher', 'admin']) {
          await tester.pumpWidget(
            _app(
              role == 'student'
                  ? const StudentHomeScreen()
                  : const AdminHomeScreen(),
              role: role,
              locale: const Locale('km'),
            ),
          );
          await tester.pumpAndSettle();
          for (var index = 0; index < (role == 'student' ? 3 : 4); index++) {
            await tester.tap(find.byType(NavigationDestination).at(index));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: '$role tab $index');
            final scroll = find
                .byWidgetPredicate(
                  (widget) =>
                      widget is Scrollable &&
                      widget.axisDirection == AxisDirection.down,
                )
                .hitTestable()
                .first;
            await tester.drag(scroll, const Offset(0, -1800));
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: '$role tab $index scrolled',
            );
          }
          await tester.pumpWidget(const SizedBox());
          await tester.pumpAndSettle();
        }
      }, () => MockClient((request) async => _response(request)));
    });
  }
  for (final size in const [Size(320, 740), Size(844, 390)]) {
    for (final scale in [1.5, 2.0]) {
      testWidgets('pages support Khmer text scale $scale at $size', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final failures = <String>[];
        await http.runWithClient(() async {
          for (final screen in _responsiveScreens()) {
            await tester.pumpWidget(_app(screen, locale: const Locale('km')));
            await tester.pumpAndSettle();
            final error = tester.takeException();
            if (error != null) {
              failures.add('${screen.runtimeType}: $error');
            }
            final scroll = find
                .byWidgetPredicate(
                  (widget) =>
                      widget is Scrollable &&
                      widget.axisDirection == AxisDirection.down,
                )
                .hitTestable();
            if (scroll.evaluate().isNotEmpty) {
              await tester.drag(scroll.first, const Offset(0, -1800));
              await tester.pumpAndSettle();
              final error = tester.takeException();
              if (error != null) {
                failures.add('${screen.runtimeType} scrolled: $error');
              }
            }
            await tester.pumpWidget(const SizedBox());
            await tester.pumpAndSettle();
          }
        }, () => MockClient((request) async => _response(request)));
        expect(failures, isEmpty);
      });
    }

    testWidgets('form actions remain reachable above the keyboard at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      final keyboard = size.height < 500 ? 180.0 : 300.0;
      await http.runWithClient(() async {
        for (final screen in _responsiveScreens().where(
          (screen) =>
              screen is LoginScreen ||
              screen is RegisterScreen ||
              screen is UserFormScreen ||
              screen is CourseFormScreen ||
              screen is SchoolResourceFormScreen ||
              screen is ScheduleFormScreen ||
              screen is AnnouncementFormScreen ||
              screen is EditProfileScreen ||
              screen is ChangePasswordScreen ||
              screen is PayScreen,
        )) {
          await tester.pumpWidget(_app(screen, locale: const Locale('km')));
          await tester.pumpAndSettle();
          final editable = find
              .byWidgetPredicate(
                (widget) => widget is TextField && !widget.readOnly,
              )
              .first;
          await tester.ensureVisible(editable);
          await tester.pumpAndSettle();
          await tester.tap(editable);
          tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: '${screen.runtimeType} keyboard',
          );
          final submit = find.byType(FilledButton).last;
          await tester.ensureVisible(submit);
          await tester.pumpAndSettle();
          expect(
            tester.getRect(submit).bottom,
            lessThanOrEqualTo(size.height - keyboard),
            reason: '${screen.runtimeType} submit',
          );
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
          tester.view.resetViewInsets();
          await tester.pumpAndSettle();
        }
      }, () => MockClient((request) async => _response(request)));
    });
  }
  for (final size in const [
    Size(320, 568),
    Size(430, 932),
    Size(844, 390),
    Size(768, 1024),
    Size(1440, 900),
  ]) {
    testWidgets('start date picker stays within safe bounds at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewInsets);
      await http.runWithClient(() async {
        await tester.pumpWidget(
          _app(
            ScheduleFormScreen(course: Course.fromJson(_courseJson)),
            locale: const Locale('km'),
          ),
        );
        await tester.pumpAndSettle();
        final field = find.widgetWithText(TextFormField, 'ថ្ងៃចាប់ផ្ដើម');
        await tester.ensureVisible(field);
        await tester.pumpAndSettle();
        await tester.tap(field);
        await tester.pumpAndSettle();
        final dialog = find.byType(DatePickerDialog);
        final material = find
            .descendant(
              of: dialog,
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is Material &&
                    widget.type != MaterialType.transparency,
              ),
            )
            .first;
        final rect = tester.getRect(material);
        expect(rect.left, greaterThanOrEqualTo(16));
        expect(rect.right, lessThanOrEqualTo(size.width - 16));
        expect(rect.top, greaterThanOrEqualTo(44 + 16));
        expect(rect.bottom, lessThanOrEqualTo(size.height - 34 - 16));
        expect(rect.width, lessThanOrEqualTo(560));
        expect(rect.height, lessThanOrEqualTo(640));
        expect(tester.takeException(), isNull);
        final labels = MaterialLocalizations.of(tester.element(dialog));
        await tester.tap(find.byTooltip(labels.inputDateModeButtonLabel));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'date input mode');
        final keyboard = size.height < 500 ? 180.0 : 260.0;
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'date input keyboard');
        final confirm = find.widgetWithText(TextButton, 'រួចរាល់');
        await tester.ensureVisible(confirm);
        await tester.pumpAndSettle();
        expect(
          tester.getRect(confirm).bottom,
          lessThanOrEqualTo(size.height - keyboard),
        );
      }, () => MockClient((request) async => _response(request)));
    });

    testWidgets('time picker remains usable at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewInsets);
      await http.runWithClient(() async {
        await tester.pumpWidget(
          _app(
            ScheduleFormScreen(course: Course.fromJson(_courseJson)),
            locale: const Locale('km'),
          ),
        );
        await tester.pumpAndSettle();
        final field = find.widgetWithText(InkWell, 'ម៉ោងចាប់ផ្ដើម').first;
        await tester.ensureVisible(field);
        await tester.pumpAndSettle();
        await tester.tap(field);
        await tester.pumpAndSettle();
        final dialog = find.byType(TimePickerDialog);
        final labels = MaterialLocalizations.of(tester.element(dialog));
        final confirm = find.widgetWithText(TextButton, labels.okButtonLabel);
        expect(
          tester.getRect(confirm).bottom,
          lessThanOrEqualTo(size.height - 34),
        );
        expect(
          tester.getRect(confirm).right,
          lessThanOrEqualTo(size.width - 16),
        );
        expect(tester.takeException(), isNull, reason: 'time dial');
        await tester.tap(find.byTooltip(labels.inputTimeModeButtonLabel));
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: dialog, matching: find.byType(TextField)),
          findsWidgets,
        );
        expect(tester.takeException(), isNull, reason: 'time input');
        final keyboard = size.height < 500 ? 180.0 : 260.0;
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'time input keyboard');
        await tester.ensureVisible(confirm);
        await tester.pumpAndSettle();
        expect(
          tester.getRect(confirm).bottom,
          lessThanOrEqualTo(size.height - keyboard),
        );
      }, () => MockClient((request) async => _response(request)));
    });
  }
  for (final width in [320.0, 430.0]) {
    testWidgets('all form dropdowns stay aligned at $width points', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await http.runWithClient(() async {
        for (final screen in <Widget>[
          const UserFormScreen(),
          const CourseFormScreen(),
          ScheduleFormScreen(course: Course.fromJson(_courseJson)),
        ]) {
          await tester.pumpWidget(_app(screen, locale: const Locale('km')));
          await tester.pumpAndSettle();
          final fields = find.byWidgetPredicate(
            (widget) => widget is DropdownButtonFormField,
          );
          final count = fields.evaluate().length;
          if (screen is! ScheduleFormScreen) expect(count, greaterThan(0));
          for (var index = 0; index < count; index++) {
            final field = fields.at(index);
            await tester.ensureVisible(field);
            await tester.pumpAndSettle();
            final fieldRect = tester.getRect(field);
            await tester.tap(field);
            await tester.pumpAndSettle();
            final menu = tester.getRect(find.byType(ListView).last);
            expect(
              menu.left,
              closeTo(fieldRect.left, 1),
              reason: '${screen.runtimeType} field $index',
            );
            expect(menu.width, closeTo(fieldRect.width, 1));
            expect(menu.height, lessThanOrEqualTo(300));
            expect(tester.takeException(), isNull);
            await tester.tapAt(const Offset(2, 2));
            await tester.pumpAndSettle();
          }
          if (screen is ScheduleFormScreen) {
            final field = find.byKey(const ValueKey('schedule-days'));
            await tester.ensureVisible(field);
            await tester.pumpAndSettle();
            final fieldRect = tester.getRect(field);
            await tester.tap(field);
            await tester.pumpAndSettle();
            final panel = find
                .ancestor(
                  of: find.byType(CheckboxMenuButton).first,
                  matching: find.byWidgetPredicate(
                    (widget) => widget is Material && widget.elevation > 0,
                  ),
                )
                .first;
            final menuRect = tester.getRect(panel);
            expect(menuRect.left, closeTo(fieldRect.left, 1));
            expect(menuRect.width, closeTo(fieldRect.width, 1));
            expect(menuRect.height, lessThanOrEqualTo(420));
            expect(tester.takeException(), isNull);
          }
          await tester.pumpWidget(const SizedBox());
          await tester.pumpAndSettle();
        }
      }, () => MockClient((request) async => _response(request)));
    });

    testWidgets('all record action menus stay inset at $width points', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await http.runWithClient(() async {
        for (final screen in <Widget>[
          const ManageUsersScreen(),
          const ManageCategoriesScreen(),
          const ManageCoursesScreen(),
          const ManageAnnouncementsScreen(),
          ManageSchedulesScreen(course: Course.fromJson(_courseJson)),
          for (final kind in SchoolResourceKind.values)
            ManageSchoolResourcesScreen(kind: kind),
        ]) {
          await tester.pumpWidget(_app(screen, locale: const Locale('km')));
          await tester.pumpAndSettle();
          final trigger = find.byType(PopupMenuButton<String>).first;
          await tester.ensureVisible(trigger);
          await tester.pumpAndSettle();
          await tester.tap(trigger);
          await tester.pumpAndSettle();
          final panel = find
              .ancestor(
                of: find.byType(PopupMenuItem<String>).first,
                matching: find.byType(Material),
              )
              .first;
          final rect = tester.getRect(panel);
          expect(rect.left, greaterThanOrEqualTo(8));
          expect(rect.right, lessThanOrEqualTo(width - 8));
          expect(rect.width, lessThan(width));
          expect(rect.bottom, lessThanOrEqualTo(740));
          expect(
            tester.takeException(),
            isNull,
            reason: '${screen.runtimeType}',
          );
          await tester.pumpWidget(const SizedBox());
          await tester.pumpAndSettle();
        }
      }, () => MockClient((request) async => _response(request)));
    });
  }
  final paginationScreens = <String, Widget>{
    'student courses': const StudentHomeScreen(),
    'student enrollments': const Scaffold(body: MyEnrollmentsTab()),
    'student announcements': const AnnouncementsScreen(),
    'payment history': PaymentHistoryScreen(
      enrollment: Enrollment.fromJson({
        ..._enrollmentJson,
        'payments': List.generate(11, (i) => _record(_paymentJson, i + 1)),
      }),
    ),
    'course schedules': CourseDetailScreen(
      course: Course.fromJson(_courseJson),
    ),
    'admin courses': const ManageCoursesScreen(),
    'categories': const ManageCategoriesScreen(),
    'teachers': const ManageSchoolResourcesScreen(
      kind: SchoolResourceKind.teacher,
    ),
    'rooms': const ManageSchoolResourcesScreen(kind: SchoolResourceKind.room),
    'admin announcements': const ManageAnnouncementsScreen(),
    'admin schedules': ManageSchedulesScreen(
      course: Course.fromJson(_courseJson),
    ),
    'users': const ManageUsersScreen(),
    'payments': const ManagePaymentsScreen(),
    'admin enrollments': const AdminHomeScreen(),
  };
  for (final entry in paginationScreens.entries) {
    testWidgets('${entry.key} exposes every record through Khmer pagination', (
      tester,
    ) async {
      await http.runWithClient(() async {
        await tester.pumpWidget(_app(entry.value, locale: const Locale('km')));
        await tester.pumpAndSettle();
        if (entry.key == 'admin enrollments') {
          await tester.tap(find.byType(NavigationDestination).at(1));
          await tester.pumpAndSettle();
        }
        await tester.scrollUntilVisible(
          find.widgetWithText(OutlinedButton, 'បន្ទាប់'),
          400,
          scrollable: find
              .byWidgetPredicate(
                (widget) =>
                    widget is Scrollable &&
                    widget.axisDirection == AxisDirection.down,
              )
              .hitTestable()
              .first,
        );
        await tester.pumpAndSettle();
        expect(find.text('ទំព័រ 1 នៃ 2'), findsOneWidget);
        final lastRecord = find.text(
          entry.key == 'payment history' ? r'$11.00' : 'Record 11',
        );
        expect(lastRecord, findsNothing);
        final next = find.widgetWithText(OutlinedButton, 'បន្ទាប់');
        await tester.ensureVisible(next);
        await tester.pumpAndSettle();
        await tester.tap(next);
        await tester.pumpAndSettle();
        expect(find.text('ទំព័រ 2 នៃ 2'), findsOneWidget);
        expect(lastRecord, findsWidgets);
        final previous = find.widgetWithText(OutlinedButton, 'មុន');
        await tester.ensureVisible(previous);
        await tester.pumpAndSettle();
        await tester.tap(previous);
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.widgetWithText(OutlinedButton, 'បន្ទាប់'),
          400,
          scrollable: find
              .byWidgetPredicate(
                (widget) =>
                    widget is Scrollable &&
                    widget.axisDirection == AxisDirection.down,
              )
              .hitTestable()
              .first,
        );
        await tester.pumpAndSettle();
        expect(find.text('ទំព័រ 1 នៃ 2'), findsOneWidget);
        expect(lastRecord, findsNothing);
        expect(tester.takeException(), isNull);
      }, () => MockClient((request) async => _manyResponse(request)));
    });
  }
  testWidgets('Khmer interface keeps course names and search data', (
    tester,
  ) async {
    const locale = Locale('km');
    await http.runWithClient(() async {
      await tester.pumpWidget(
        _app(const StudentHomeScreen(), role: 'student', locale: locale),
      );
      await tester.pumpAndSettle();
      final search = find.byType(TextField).first;
      await tester.enterText(search, 'Flutter');
      await tester.pumpAndSettle(const Duration(milliseconds: 500));
      expect(find.text('វគ្គសិក្សា'), findsWidgets);
      expect(find.text('Mobile App Development with Flutter'), findsOneWidget);
      expect(tester.widget<TextField>(search).controller!.text, 'Flutter');
      await tester.tap(find.byType(NavigationDestination).at(1));
      await tester.pumpAndSettle();
      expect(find.text('ការចុះឈ្មោះរបស់ខ្ញុំ'), findsOneWidget);
      expect(find.byIcon(Icons.language_rounded), findsNothing);
      expect(tester.takeException(), isNull);
    }, () => MockClient((request) async => _response(request)));
  });
  testWidgets(
    'existing enrollments lead back to enrollment and payment actions',
    (tester) async {
      await http.runWithClient(() async {
        await tester.pumpWidget(
          _app(const StudentHomeScreen(), role: 'student'),
        );
        await tester.pumpAndSettle();
        final title = find.text(_courseJson['title'] as String);
        await tester.ensureVisible(title);
        await tester.pumpAndSettle();
        await tester.tap(title);
        await tester.pumpAndSettle();
        expect(find.text('Enroll now'), findsNothing);
        await tester.ensureVisible(find.text('View my enrollment'));
        await tester.tap(find.text('View my enrollment'));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<NavigationBar>(find.byType(NavigationBar))
              .selectedIndex,
          1,
        );
        expect(tester.takeException(), isNull);
      }, () => MockClient((request) async => _response(request)));
    },
  );
  testWidgets('students can view all announcements and open full details', (
    tester,
  ) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(_app(const StudentHomeScreen(), role: 'student'));
      await tester.pumpAndSettle();
      final bellBadge = find.descendant(
        of: find.byTooltip('Announcements'),
        matching: find.byType(Badge),
      );
      expect(tester.widget<Badge>(bellBadge).isLabelVisible, isTrue);
      await tester.ensureVisible(find.byTooltip('Announcements'));
      await tester.tap(find.byTooltip('Announcements'));
      await tester.pumpAndSettle();
      expect(find.byType(AnnouncementsScreen), findsOneWidget);
      await tester.tap(find.text('Enrollment update'));
      await tester.pumpAndSettle();
      expect(find.byType(AnnouncementDetailScreen), findsOneWidget);
      expect(
        find.widgetWithText(SelectableText, 'New classes are available.'),
        findsOneWidget,
      );
      expect(find.text('Nov 24, 2026'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(tester.widget<Badge>(bellBadge).isLabelVisible, isFalse);
    }, () => MockClient((request) async => _response(request)));
  });

  testWidgets(
    'a cached announcement that becomes hidden cannot show its old content',
    (tester) async {
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            _app(
              const AnnouncementDetailScreen(
                announcement: Announcement(
                  id: 1,
                  title: 'Old title',
                  content: 'Old private content',
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.text('This announcement is no longer public.'),
            findsOneWidget,
          );
          expect(find.text('Old private content'), findsNothing);
          expect(tester.takeException(), isNull);
        },
        () => MockClient(
          (request) async => http.Response('{"message":"Not found"}', 404),
        ),
      );
    },
  );

  testWidgets('admins can preview a hidden announcement without publishing it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final content = List.filled(
      12,
      'សូមស្វាគមន៍សិស្សទាំងអស់។ New class dates and school updates are available.',
    ).join('\n\n');
    var requests = 0;
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          _app(
            AnnouncementFormScreen(
              item: ManagedAnnouncement(
                id: 1,
                title:
                    'Draft update for students about classes and school events',
                content: content,
                imageUrl: null,
                isActive: false,
                createdAt: '2026-11-24',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Preview'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Preview'));
        await tester.pumpAndSettle();
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        await tester.pumpAndSettle();
        expect(find.text('Announcement preview'), findsOneWidget);
        expect(find.widgetWithText(SelectableText, content), findsOneWidget);
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -1800),
        );
        await tester.pumpAndSettle();
        expect(requests, 0);
        expect(tester.takeException(), isNull);
      },
      () => MockClient((request) async {
        requests++;
        return _response(request);
      }),
    );
  });
  testWidgets('profile details are read only and editing opens from settings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app(const Scaffold(body: ProfileTab())));
    await tester.pumpAndSettle();
    expect(find.text('Admin'), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
    final phone = tester.widget<ListTile>(
      find.widgetWithText(ListTile, 'Phone'),
    );
    final email = tester.widget<ListTile>(
      find.widgetWithText(ListTile, 'Email'),
    );
    expect(phone.onTap, isNull);
    expect(phone.trailing, isNull);
    expect(email.onTap, isNull);
    expect(find.text('Not added'), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byType(UserAvatar),
        matching: find.byType(InkWell),
      ),
      findsNothing,
    );
    await tester.tap(find.text('Not added'));
    await tester.pumpAndSettle();
    expect(find.byType(EditProfileScreen), findsNothing);
    await tester.ensureVisible(find.text('Edit profile'));
    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();
    expect(find.byType(EditProfileScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Change password'));
    await tester.tap(find.text('Change password'));
    await tester.pumpAndSettle();
    expect(find.byType(ChangePasswordScreen), findsOneWidget);
    expect(find.text('Current password'), findsOneWidget);
    expect(find.text('Confirm new password'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('new user submits the selected role and inactive status', (
    tester,
  ) async {
    Map<String, dynamic>? submitted;
    await http.runWithClient(
      () async {
        await tester.pumpWidget(_app(const ManageUsersScreen()));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FloatingActionButton, 'New'));
        await tester.pumpAndSettle();
        final select = find.byType(DropdownButtonFormField<String>);
        expect(tester.getTopLeft(select).dy, lessThan(220));
        await tester.tap(select);
        await tester.pumpAndSettle();
        expect(find.text('Staff'), findsNothing);
        expect(find.text('Teacher'), findsWidgets);
        await tester.tap(find.text('Student').last);
        await tester.pumpAndSettle();
        final status = find.byType(DropdownButtonFormField<bool>);
        await tester.ensureVisible(status);
        await tester.tap(status);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Inactive').last);
        await tester.pumpAndSettle();
        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'New student');
        await tester.enterText(fields.at(1), 'newstudent@gmail.com');
        await tester.enterText(fields.at(3), 'password');
        await tester.enterText(fields.at(4), 'different');
        await tester.ensureVisible(find.widgetWithText(FilledButton, 'Create'));
        await tester.tap(find.widgetWithText(FilledButton, 'Create'));
        await tester.pumpAndSettle();
        expect(find.text('Passwords do not match'), findsOneWidget);
        expect(submitted, isNull);
        await tester.ensureVisible(fields.at(4));
        await tester.enterText(fields.at(4), 'password');
        await tester.ensureVisible(find.widgetWithText(FilledButton, 'Create'));
        await tester.tap(find.widgetWithText(FilledButton, 'Create'));
        await tester.pumpAndSettle();
        expect(submitted?['role'], 'student');
        expect(submitted?['is_active'], isFalse);
        expect(submitted?['email'], 'newstudent@gmail.com');
        expect(submitted?['password_confirmation'], 'password');
        expect(find.text('User created.'), findsOneWidget);
        expect(find.byType(UserFormScreen), findsNothing);
        expect(tester.takeException(), isNull);
      },
      () => MockClient((request) async {
        if (request.method == 'POST' && request.url.path.endsWith('/users')) {
          submitted = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'data': {...submitted!, 'id': 3},
            }),
            201,
          );
        }
        return _response(request, empty: true);
      }),
    );
  });

  testWidgets(
    'editing another user requires their old password for a password change',
    (tester) async {
      Map<String, dynamic>? submitted;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(_app(const ManageUsersScreen()));
          await tester.pumpAndSettle();
          await tester.tap(find.text('student@example.com'));
          await tester.pumpAndSettle();
          final fields = find.byType(TextFormField);
          expect(find.text('Current password'), findsOneWidget);
          final status = find.byType(DropdownButtonFormField<bool>);
          await tester.ensureVisible(status);
          await tester.tap(status);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Inactive').last);
          await tester.pumpAndSettle();
          await tester.ensureVisible(fields.at(4));
          await tester.enterText(fields.at(4), 'new-password');
          await tester.ensureVisible(fields.at(5));
          await tester.enterText(fields.at(5), 'new-password');
          await tester.ensureVisible(find.widgetWithText(FilledButton, 'Save'));
          await tester.tap(find.widgetWithText(FilledButton, 'Save'));
          await tester.pumpAndSettle();
          expect(
            tester.state<FormFieldState<String>>(fields.at(3)).errorText,
            'Enter the current password',
          );
          expect(submitted, isNull);
          await tester.ensureVisible(fields.at(3));
          await tester.enterText(fields.at(3), 'student-old');
          await tester.ensureVisible(find.widgetWithText(FilledButton, 'Save'));
          await tester.tap(find.widgetWithText(FilledButton, 'Save'));
          await tester.pumpAndSettle();
          expect(submitted?['current_password'], 'student-old');
          expect(submitted?['is_active'], isFalse);
          expect(submitted?['password'], 'new-password');
          expect(submitted?['password_confirmation'], 'new-password');
          expect(find.text('User updated.'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
        () => MockClient((request) async {
          if (request.method == 'POST' &&
              request.url.path.endsWith('/users/2')) {
            submitted = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'data': {...submitted!, 'id': 2},
              }),
              200,
            );
          }
          return _response(request);
        }),
      );
    },
  );

  testWidgets('editing your own user keeps the role dropdown disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        UserFormScreen(
          user: User(
            id: 1,
            name: 'Admin',
            email: 'admin@gmail.com',
            role: 'admin',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final select = tester.widget<DropdownButtonFormField<String>>(
      find.byType(DropdownButtonFormField<String>),
    );
    expect(select.onChanged, isNull);
    expect(
      tester
          .widget<DropdownButtonFormField<bool>>(
            find.byType(DropdownButtonFormField<bool>),
          )
          .onChanged,
      isNull,
    );
    expect(find.text('This account’s role cannot be changed.'), findsOneWidget);
    expect(find.text('Current password'), findsOneWidget);
    expect(find.text('Confirm new password'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'course deletion uses a red confirmation and cancel keeps the course',
    (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var deleted = false;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(_app(const ManageCoursesScreen()));
          await tester.pumpAndSettle();
          await tester.tap(find.byType(PopupMenuButton<String>));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Delete'));
          await tester.pumpAndSettle();
          expect(find.text('Delete course?'), findsOneWidget);
          final confirm = tester.widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Delete'),
          );
          expect(confirm.style?.backgroundColor?.resolve({}), AppColors.error);
          await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsNothing);
          expect(deleted, isFalse);
          expect(find.text(_courseJson['title'] as String), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
        () => MockClient((request) async {
          if (request.method == 'DELETE') deleted = true;
          return _response(request);
        }),
      );
    },
  );

  testWidgets('overview lists return to dashboard and keep their filters', (
    tester,
  ) async {
    final requests = <Uri>[];
    await http.runWithClient(
      () async {
        for (final entry in <(String, String, String?, String?)>[
          ('All requests', '/admin/enrollments', null, null),
          ('Approved', '/admin/enrollments', 'status', 'approved'),
          ('Rejected', '/admin/enrollments', 'status', 'rejected'),
          ('Dropped', '/admin/enrollments', 'status', 'dropped'),
          ('Students', '/admin/users', 'role', 'student'),
          ('Active courses', '/admin/courses', null, null),
        ]) {
          await tester.pumpWidget(_app(const AdminHomeScreen()));
          await tester.pumpAndSettle();
          await Scrollable.ensureVisible(
            tester.element(find.text(entry.$1)),
            alignment: 0.5,
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(entry.$1));
          await tester.pumpAndSettle();
          expect(find.byType(BackButton), findsOneWidget);
          final request = requests.lastWhere(
            (uri) => uri.path.endsWith(entry.$2),
          );
          if (entry.$3 != null) {
            expect(request.queryParameters[entry.$3], entry.$4);
          }
          if (entry.$1 == 'Active courses') {
            expect(
              tester
                  .widget<CategoryChip>(
                    find.widgetWithText(CategoryChip, 'Published'),
                  )
                  .selected,
              isTrue,
            );
          }
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<NavigationBar>(find.byType(NavigationBar))
                .selectedIndex,
            0,
          );
          expect(find.byType(BackButton), findsNothing);
          expect(tester.takeException(), isNull, reason: entry.$1);
          await tester.pumpWidget(const SizedBox());
          await tester.pumpAndSettle();
        }
      },
      () => MockClient((request) async {
        requests.add(request.url);
        return _response(request, empty: true);
      }),
    );
  });

  testWidgets(
    'payments start with All and show the shared empty illustration',
    (tester) async {
      final requests = <Uri>[];
      await http.runWithClient(
        () async {
          await tester.pumpWidget(_app(const ManagePaymentsScreen()));
          await tester.pumpAndSettle();
          final chips = tester
              .widgetList<CategoryChip>(find.byType(CategoryChip))
              .toList();
          expect(chips.first.label, 'All');
          expect(chips.first.selected, isTrue);
          expect(requests.last.queryParameters.containsKey('status'), isFalse);
          expect(find.text('No payments yet'), findsOneWidget);
          expect(find.byType(EnrollmentIllustration), findsOneWidget);
          await tester.tap(find.widgetWithText(CategoryChip, 'Pending'));
          await tester.pumpAndSettle();
          expect(requests.last.queryParameters['status'], 'pending');
          expect(find.byType(EnrollmentIllustration), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
        () => MockClient((request) async {
          requests.add(request.url);
          return _response(request, empty: true);
        }),
      );
    },
  );

  for (final width in [320.0, 430.0]) {
    testWidgets('empty catalog and enrollments fit a $width point phone', (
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
        expect(find.text('No courses found'), findsOneWidget);
        expect(
          tester.getCenter(find.text('No courses found')).dx,
          closeTo(width / 2, 1),
        );
        expect(find.text('Computer'), findsNothing);
        await tester.tap(find.byType(NavigationDestination).at(1));
        await tester.pumpAndSettle();
        expect(find.text('No enrollments yet.'), findsOneWidget);
        expect(find.text('Browse courses'), findsNothing);
        await tester.tap(find.byType(NavigationDestination).at(0));
        await tester.pumpAndSettle();
        expect(find.text('No courses found'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }, () => MockClient((request) async => _response(request, empty: true)));
    });
  }

  final course = Course.fromJson(_courseJson);
  for (final language in ['en', 'km']) {
    for (final size in const [
      Size(320, 740),
      Size(430, 932),
      Size(844, 390),
      Size(768, 1024),
      Size(1440, 900),
    ]) {
      testWidgets('student and administrator tabs fit $size in $language', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.padding = size.width > size.height
            ? const FakeViewPadding(left: 44, right: 44, bottom: 21)
            : const FakeViewPadding(top: 44, bottom: 34);
        addTearDown(tester.view.resetPadding);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await http.runWithClient(() async {
          for (final role in ['student', 'teacher', 'admin']) {
            final locale = Locale(language);
            await tester.pumpWidget(
              _app(
                role == 'student'
                    ? const StudentHomeScreen()
                    : const AdminHomeScreen(),
                role: role,
                locale: locale,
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

    for (final size in const [
      Size(320, 740),
      Size(430, 932),
      Size(844, 390),
      Size(768, 1024),
      Size(1440, 900),
    ]) {
      testWidgets(
        'detail, management and form screens fit $size in $language',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.padding = size.width > size.height
              ? const FakeViewPadding(left: 44, right: 44, bottom: 21)
              : const FakeViewPadding(top: 44, bottom: 34);
          addTearDown(tester.view.resetPadding);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final screens = _responsiveScreens();
          await http.runWithClient(() async {
            for (final screen in screens) {
              final locale = Locale(language);
              await tester.pumpWidget(_app(screen, locale: locale));
              await tester.pumpAndSettle();
              expect(
                tester.takeException(),
                isNull,
                reason: '${screen.runtimeType}',
              );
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
        },
      );
    }
  }
  for (final width in [320.0, 430.0]) {
    testWidgets('all list empty states fit a $width point phone', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await http.runWithClient(() async {
        for (final screen in <Widget>[
          const ManageCoursesScreen(),
          ManageSchedulesScreen(course: course),
          for (final kind in SchoolResourceKind.values)
            ManageSchoolResourcesScreen(kind: kind),
          const ManageUsersScreen(),
          const ManagePaymentsScreen(),
          const ManageAnnouncementsScreen(),
          const Scaffold(body: AdminEnrollmentsTab()),
          PaymentHistoryScreen(
            enrollment: Enrollment.fromJson({
              ..._enrollmentJson,
              'payments': [],
            }),
          ),
        ]) {
          await tester.pumpWidget(_app(screen));
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: '${screen.runtimeType}',
          );
          expect(find.byType(CircularProgressIndicator), findsNothing);
          expect(find.byType(EmptyState), findsOneWidget);
          expect(find.byType(EnrollmentIllustration), findsOneWidget);
          expect(
            tester.getCenter(find.byType(EmptyState)).dx,
            closeTo(width / 2, 1),
          );
          final buttons = find.byType(FloatingActionButton);
          if (buttons.evaluate().isNotEmpty) {
            expect(
              find.widgetWithText(FloatingActionButton, 'New'),
              findsOneWidget,
            );
            final theme = Theme.of(tester.element(buttons));
            expect(
              theme.floatingActionButtonTheme.backgroundColor,
              AppColors.ink,
            );
            expect(
              theme.floatingActionButtonTheme.foregroundColor,
              Colors.white,
            );
          }
          await tester.pumpWidget(const SizedBox());
          await tester.pumpAndSettle();
        }
      }, () => MockClient((request) async => _response(request, empty: true)));
    });
  }

  testWidgets('management error states render without a live API', (
    tester,
  ) async {
    await http.runWithClient(
      () async {
        await tester.pumpWidget(_app(const ManageCoursesScreen()));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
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
  testWidgets('room create edit and delete each show a toast', (tester) async {
    final records = <Map<String, dynamic>>[];
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          _app(
            const ManageSchoolResourcesScreen(kind: SchoolResourceKind.room),
            role: 'teacher',
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('No rooms yet'), findsOneWidget);
        await tester.tap(find.text('New'));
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
        expect(find.text('Room created.'), findsOneWidget);
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        await tester.tap(find.text('B201'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField).first, 'B202');
        await tester.ensureVisible(find.text('Save'));
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(find.text('B202'), findsOneWidget);
        expect(find.text('Room updated.'), findsOneWidget);
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(PopupMenuButton<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
        await tester.pumpAndSettle();
        expect(find.text('Room deleted.'), findsOneWidget);
        expect(find.text('No rooms yet'), findsOneWidget);
        expect(records, isEmpty);
        expect(tester.takeException(), isNull);
      },
      () => MockClient((request) async {
        if (request.method == 'POST') {
          final entry = jsonDecode(request.body) as Map<String, dynamic>;
          records.add({...entry, 'id': 2, 'schedules_count': 0});
          return http.Response(jsonEncode({'data': records.single}), 201);
        }
        if (request.method == 'PUT') {
          final entry = jsonDecode(request.body) as Map<String, dynamic>;
          records[0] = {...records.single, ...entry};
          return http.Response(jsonEncode({'data': records.single}), 200);
        }
        if (request.method == 'DELETE') {
          records.clear();
          return http.Response('{"success":true}', 200);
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
          expect(find.text(course.title), findsNothing);
          final selects = find.byType(OptionSheetField<int>);
          await tester.tap(selects.first);
          await tester.pumpAndSettle();
          expect(find.byType(BottomSheet), findsOneWidget);
          await tester.tap(find.text('Teacher').last);
          await tester.pumpAndSettle();
          expect(find.byType(BottomSheet), findsNothing);
          await tester.ensureVisible(selects.last);
          await tester.tap(selects.last);
          await tester.pumpAndSettle();
          expect(find.text('40 seats'), findsOneWidget);
          await tester.tap(find.text('A101').last);
          await tester.pumpAndSettle();
          expect(find.text('A101  ·  40 seats', findRichText: true), findsOne);

          // Picking only the start date fills the end date from the
          // course length (5 months): Dec 25 -> May 25.
          final startField = find.widgetWithText(TextFormField, 'Start date');
          await tester.ensureVisible(startField);
          await tester.tap(startField);
          await tester.pumpAndSettle();
          expect(find.byType(DatePickerDialog), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'Calendar layout');
          await tester.tap(find.byTooltip('Switch to input'));
          await tester.pumpAndSettle();
          await tester.enterText(
            find.descendant(
              of: find.byType(DatePickerDialog),
              matching: find.byType(TextField),
            ),
            '12/25/2026',
          );
          await tester.tap(find.text('Done'));
          await tester.pumpAndSettle();
          expect(find.text('Dec 25, 2026'), findsOneWidget);
          expect(find.text('May 25, 2027'), findsOneWidget);

          // Changing the start keeps the same course length.
          await tester.tap(startField);
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Switch to input'));
          await tester.pumpAndSettle();
          await tester.enterText(
            find.descendant(
              of: find.byType(DatePickerDialog),
              matching: find.byType(TextField),
            ),
            '12/01/2026',
          );
          await tester.tap(find.text('Done'));
          await tester.pumpAndSettle();
          expect(find.text('Dec 1, 2026'), findsOneWidget);
          expect(find.text('May 1, 2027'), findsOneWidget);

          final afternoon = find.byKey(const ValueKey('shift-afternoon'));
          await tester.ensureVisible(afternoon);
          await tester.tap(afternoon);
          await tester.pumpAndSettle();
          await tester.ensureVisible(
            find.byKey(const ValueKey('schedule-days')),
          );
          await tester.tap(find.byKey(const ValueKey('schedule-days')));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Select all'));
          await tester.pumpAndSettle();
          expect(find.text('Every day'), findsOneWidget);
          await tester.tap(find.text('Select all'));
          await tester.pumpAndSettle();
          expect(find.text('Every day'), findsNothing);
          await tester.tap(find.text('Monday'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Wednesday'));
          await tester.pumpAndSettle();
          await tester.tapAt(const Offset(2, 2));
          await tester.pumpAndSettle();
          expect(find.byType(CheckboxMenuButton), findsNothing);
          expect(find.text('Mon'), findsOneWidget);
          expect(find.text('Wed'), findsOneWidget);
          await tester.ensureVisible(find.text('Create'));
          await tester.tap(find.text('Create'));
          await tester.pumpAndSettle();
          expect(submitted?['teacher_id'], 1);
          expect(submitted?['room_id'], 1);
          expect(submitted?['start_date'], '2026-12-01');
          expect(submitted?['end_date'], '2027-05-01');
          expect(submitted?['shift'], 'afternoon');
          expect(submitted?['days'], ['Mon', 'Wed']);
          expect(submitted?['start_time'], '13:30');
          expect(submitted?['end_time'], '15:00');
          expect(submitted?['is_active'], isTrue);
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
              .widget<OptionSheetField<int>>(
                find.byType(OptionSheetField<int>).first,
              )
              .initialValue,
          3,
        );
        expect(find.text('New teacher'), findsOneWidget);
        expect(find.text('Teacher created.'), findsOneWidget);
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
  for (final payAtSchool in <bool?>[true, false, null]) {
    testWidgets(
      'new enrollment continues to payment or free review, cash selected: $payAtSchool',
      (tester) async {
        tester.view.physicalSize = const Size(430, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var created = false;
        var cashSelected = false;
        final free = payAtSchool == null;
        final pending = <String, dynamic>{
          ..._enrollmentJson,
          'course': {..._courseJson, 'fee': free ? 0 : 400},
          'status': 'pending',
          'payments': [],
          'payment_summary': {
            'fee': free ? 0 : 400,
            'verified': 0,
            'pending': 0,
            'remaining': free ? 0 : 400,
            'is_fully_paid': free,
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
            final enrollLabel = free ? 'Enroll now' : 'Enroll & pay';
            await tester.scrollUntilVisible(
              find.text(enrollLabel),
              300,
              scrollable: find
                  .byWidgetPredicate(
                    (widget) =>
                        widget is Scrollable &&
                        widget.axisDirection == AxisDirection.down,
                  )
                  .hitTestable()
                  .first,
            );
            await tester.pumpAndSettle();
            await tester.tap(find.text(enrollLabel));
            await tester.pumpAndSettle();
            await tester.tap(
              find.widgetWithText(FilledButton, free ? 'Enroll' : 'Continue'),
            );
            await tester.pumpAndSettle();
            expect(created, isTrue);
            if (free) {
              expect(find.byType(PayScreen), findsNothing);
              expect(find.text('Enrollment under review'), findsOneWidget);
              await tester.tap(find.text('View enrollments'));
              await tester.pumpAndSettle();
            } else if (payAtSchool == true) {
              expect(find.byType(PayScreen), findsOneWidget);
              await tester.ensureVisible(find.text('Pay at school'));
              await tester.tap(find.text('Pay at school'));
              await tester.pumpAndSettle();
              expect(cashSelected, isTrue);
            } else {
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
            expect(
              find.text(
                free
                    ? 'Enrollment under review'
                    : payAtSchool == true
                    ? 'Cash payment pending'
                    : 'Payment needed',
              ),
              findsOneWidget,
            );
            expect(
              find.text('Make payment'),
              payAtSchool == false ? findsOneWidget : findsNothing,
            );
            expect(tester.takeException(), isNull);
          },
          () => MockClient((request) async {
            if (free && request.url.path.endsWith('/courses')) {
              return http.Response(
                jsonEncode({
                  'data': [
                    {..._courseJson, 'fee': 0},
                  ],
                }),
                200,
              );
            }
            if (free && request.url.path.endsWith('/courses/1')) {
              return http.Response(
                jsonEncode({
                  'data': {..._courseJson, 'fee': 0},
                }),
                200,
              );
            }
            if (request.method == 'POST' &&
                request.url.path.endsWith('/payments')) {
              cashSelected = true;
              pending['payments'] = [
                {
                  'id': 1,
                  'enrollment_id': 1,
                  'amount': 400,
                  'payment_method': 'cash',
                  'status': 'pending',
                },
              ];
              pending['payment_summary'] = {
                'fee': 400,
                'verified': 0,
                'pending': 400,
                'remaining': 0,
                'is_fully_paid': false,
              };
              return http.Response(
                jsonEncode({'message': 'Pay at the school office.'}),
                201,
              );
            }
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
