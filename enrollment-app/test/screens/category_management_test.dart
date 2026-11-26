import 'dart:convert';

import 'package:enrollment_sys_app/core/app_theme.dart';
import 'package:enrollment_sys_app/models/user.dart';
import 'package:enrollment_sys_app/models/course.dart';
import 'package:enrollment_sys_app/providers/auth_provider.dart';
import 'package:enrollment_sys_app/providers/manage_courses_provider.dart';
import 'package:enrollment_sys_app/screens/admin/course_form_screen.dart';
import 'package:enrollment_sys_app/screens/admin/course_content_screen.dart';
import 'package:enrollment_sys_app/screens/admin/manage_categories_screen.dart';
import 'package:enrollment_sys_app/screens/admin/manage_schedules_screen.dart';
import 'package:enrollment_sys_app/screens/admin/schedule_form_screen.dart';
import 'package:enrollment_sys_app/widgets/option_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

class _Auth extends AuthProvider {
  @override
  User get user => const User(
    id: 1,
    name: 'Admin',
    email: 'admin@example.com',
    role: 'admin',
  );
}

Widget _app(Widget screen) => MultiProvider(
  providers: [
    ChangeNotifierProvider<AuthProvider>(create: (_) => _Auth()),
    ChangeNotifierProvider(create: (_) => ManageCoursesProvider()),
  ],
  child: MaterialApp(theme: AppTheme.light, home: screen),
);

http.Response _response(Object data, {int status = 200}) => http.Response(
  jsonEncode({'data': data}),
  status,
  headers: {'content-type': 'application/json'},
);

void main() {
  testWidgets('categories can be created, renamed and deleted from the list', (
    tester,
  ) async {
    final categories = <Map<String, dynamic>>[];
    await http.runWithClient(
      () async {
        await tester.pumpWidget(_app(const ManageCategoriesScreen()));
        await tester.pumpAndSettle();
        expect(find.text('No categories yet'), findsOneWidget);
        await tester.tap(find.widgetWithText(FloatingActionButton, 'New'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(categories, isEmpty);
        await tester.tap(find.widgetWithText(FloatingActionButton, 'New'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Create'));
        await tester.pumpAndSettle();
        expect(
          tester
              .state<FormFieldState<String>>(find.byType(TextFormField))
              .errorText,
          'Enter a category name',
        );
        await tester.enterText(find.byType(TextFormField), 'Mathematics');
        await tester.tap(find.widgetWithText(FilledButton, 'Create'));
        await tester.pumpAndSettle();
        expect(find.text('Mathematics'), findsOneWidget);
        await tester.tap(find.text('Mathematics'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(
          tester
              .widget<TextFormField>(find.byType(TextFormField))
              .controller!
              .text,
          'Mathematics',
        );
        await tester.enterText(find.byType(TextFormField), 'Science');
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();
        expect(find.text('Science'), findsOneWidget);
        await tester.tap(find.byType(PopupMenuButton<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
        await tester.pumpAndSettle();
        expect(find.text('No categories yet'), findsOneWidget);
        expect(categories, isEmpty);
        expect(tester.takeException(), isNull);
      },
      () => MockClient((request) async {
        if (request.method == 'POST') {
          final fields = jsonDecode(request.body) as Map<String, dynamic>;
          final category = {
            ...fields,
            'id': 3,
            'slug': 'mathematics',
            'courses_count': 0,
          };
          categories.add(category);
          return _response(category, status: 201);
        }
        if (request.method == 'PUT') {
          categories.single['name'] = (jsonDecode(request.body) as Map)['name'];
          return _response(categories.single);
        }
        if (request.method == 'DELETE') {
          categories.clear();
          return _response({});
        }
        return _response(categories);
      }),
    );
  });

  testWidgets(
    'adding a category in the course form selects it and submits its slug',
    (tester) async {
      final categories = <Map<String, dynamic>>[
        {'id': 1, 'name': 'Computer', 'slug': 'computer'},
      ];
      Map<String, dynamic>? submitted;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(_app(const CourseFormScreen()));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.byTooltip('Add category'));
          await tester.tap(find.byTooltip('Add category'));
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsOneWidget);
          await tester.enterText(
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(TextFormField),
            ),
            'Mathematics',
          );
          await tester.tap(find.widgetWithText(FilledButton, 'Create'));
          await tester.pumpAndSettle();
          expect(find.text('Mathematics'), findsWidgets);
          await tester.pump(const Duration(seconds: 5));
          await tester.pumpAndSettle();
          final fields = find.byType(TextFormField);
          await tester.ensureVisible(fields.at(0));
          await tester.enterText(fields.at(0), 'Algebra');
          await tester.ensureVisible(fields.at(1));
          await tester.enterText(fields.at(1), '50');
          await tester.enterText(fields.at(2), '2');
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.widgetWithText(FilledButton, 'Next'));
          await tester.pumpAndSettle();
          await tester.tap(find.widgetWithText(FilledButton, 'Next'));
          await tester.pumpAndSettle();
          expect(submitted?['category'], 'mathematics');
          expect(submitted?['title'], 'Algebra');
          expect(submitted?['is_active'], '0');
          expect(find.byType(CourseContentScreen), findsOneWidget);
          expect(find.byKey(const ValueKey('add-lesson')), findsOneWidget);
          await tester.pump(const Duration(seconds: 5));
          await tester.ensureVisible(find.text('Next: class schedule'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Next: class schedule'));
          await tester.pumpAndSettle();
          expect(find.byType(ScheduleFormScreen), findsOneWidget);
          expect(find.text('Teacher'), findsOneWidget);
          expect(find.text('Start date'), findsOneWidget);
          expect(find.text('End date'), findsOneWidget);
          await tester.pageBack();
          await tester.pumpAndSettle();
          expect(find.byType(ManageSchedulesScreen), findsOneWidget);
          await tester.tap(find.byTooltip('Course actions'));
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<PopupMenuItem<String>>(
                  find.widgetWithText(PopupMenuItem<String>, 'Publish course'),
                )
                .enabled,
            isFalse,
          );
          expect(tester.takeException(), isNull);
        },
        () => MockClient((request) async {
          if (request.method == 'POST' &&
              request.url.path.endsWith('/categories')) {
            final category = {
              'id': 3,
              'name': 'Mathematics',
              'slug': 'mathematics',
            };
            categories.add(category);
            return _response(category, status: 201);
          }
          if (request.url.path.endsWith('/categories')) {
            return _response(categories);
          }
          if (request.method == 'POST' &&
              request.url.path.endsWith('/courses')) {
            submitted = {
              for (final match in RegExp(
                r'name="([^"]+)"\r\n\r\n([^\r]*)',
              ).allMatches(request.body))
                match.group(1)!: match.group(2)!,
            };
            return _response({
              ...submitted!,
              'id': 10,
              'fee': 50,
              'duration_months': 2,
            }, status: 201);
          }
          return _response([]);
        }),
      );
    },
  );

  testWidgets(
    'failed category load disables course submission and can be retried',
    (tester) async {
      var fail = true;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(_app(const CourseFormScreen()));
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<FilledButton>(find.widgetWithText(FilledButton, 'Next'))
                .onPressed,
            isNull,
          );
          fail = false;
          await tester.ensureVisible(find.text('Retry categories'));
          await tester.tap(find.text('Retry categories'));
          await tester.pumpAndSettle();
          expect(find.text('Retry categories'), findsNothing);
          expect(
            tester
                .widget<FilledButton>(find.widgetWithText(FilledButton, 'Next'))
                .onPressed,
            isNotNull,
          );
          expect(tester.takeException(), isNull);
        },
        () => MockClient(
          (request) async => fail
              ? http.Response(
                  jsonEncode({'message': 'Category service unavailable.'}),
                  500,
                )
              : _response([
                  {'id': 1, 'name': 'Computer', 'slug': 'computer'},
                ]),
        ),
      );
    },
  );

  testWidgets(
    'editing a course saves its duration before setting up and publishing a class',
    (tester) async {
      final course = <String, dynamic>{
        'id': 10,
        'title': 'Algebra',
        'category': 'computer',
        'description': '',
        'level': 'Beginner',
        'fee': 50,
        'duration_months': 3,
        'is_active': false,
      };
      final schedules = <Map<String, dynamic>>[];
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            _app(CourseFormScreen(course: Course.fromJson(course))),
          );
          await tester.pumpAndSettle();
          final duration = find.widgetWithText(
            TextFormField,
            'Duration (months)',
          );
          await tester.ensureVisible(duration);
          await tester.enterText(duration, '2');
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.widgetWithText(FilledButton, 'Next'));
          await tester.tap(find.widgetWithText(FilledButton, 'Next'));
          await tester.pumpAndSettle();
          expect(course['duration_months'], 2);
          expect(find.byType(CourseContentScreen), findsOneWidget);
          await tester.pump(const Duration(seconds: 5));
          await tester.ensureVisible(find.text('Next: class schedule'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Next: class schedule'));
          await tester.pumpAndSettle();
          expect(find.byType(ScheduleFormScreen), findsOneWidget);
          await tester.pump(const Duration(seconds: 5));
          await tester.pumpAndSettle();
          final selects = find.byType(OptionSheetField<int>);
          await tester.tap(selects.first);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Ms Dara').last);
          await tester.pumpAndSettle();
          await tester.ensureVisible(selects.last);
          await tester.tap(selects.last);
          await tester.pumpAndSettle();
          await tester.tap(find.text('A101').last);
          await tester.pumpAndSettle();
          // The end date follows the 2-month course length from today.
          final today = DateUtils.dateOnly(DateTime.now());
          final lastDay = DateTime(today.year, today.month + 3, 0).day;
          String iso(DateTime d) =>
              '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
          final start = iso(today);
          final end = iso(
            DateTime(today.year, today.month + 2, today.day.clamp(1, lastDay)),
          );
          await tester.ensureVisible(
            find.byKey(const ValueKey('schedule-days')),
          );
          await tester.tap(find.byKey(const ValueKey('schedule-days')));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Monday'));
          await tester.pumpAndSettle();
          await tester.tapAt(const Offset(2, 2));
          await tester.pumpAndSettle();
          expect(find.byType(CheckboxMenuButton), findsNothing);
          await tester.ensureVisible(find.widgetWithText(FilledButton, 'Save'));
          await tester.tap(find.widgetWithText(FilledButton, 'Save'));
          await tester.pumpAndSettle();
          expect(schedules.single, containsPair('teacher_id', 1));
          expect(schedules.single, containsPair('room_id', 1));
          expect(schedules.single, containsPair('start_date', start));
          expect(schedules.single, containsPair('end_date', end));
          expect(find.byType(ManageSchedulesScreen), findsOneWidget);
          await tester.tap(find.byTooltip('Course actions'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Publish course'));
          await tester.pumpAndSettle();
          expect(course['is_active'], isTrue);
          expect(find.text('Published'), findsOneWidget);
          expect(
            find.text('Choose a class to edit, or add a new class.'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
        () => MockClient((request) async {
          final path = request.url.path;
          if (path.endsWith('/categories')) {
            return _response([
              {'id': 1, 'name': 'Computer', 'slug': 'computer'},
            ]);
          }
          if (path.endsWith('/teachers')) {
            return _response([
              {'id': 1, 'name': 'Ms Dara', 'is_active': true},
            ]);
          }
          if (path.endsWith('/rooms')) {
            return _response([
              {'id': 1, 'name': 'A101', 'capacity': 30, 'is_active': true},
            ]);
          }
          if (path.endsWith('/schedules')) {
            if (request.method == 'POST') {
              schedules.add({
                ...jsonDecode(request.body) as Map<String, dynamic>,
                'id': 1,
                'teacher_name': 'Ms Dara',
                'room_number': 'A101',
                'status': 'ongoing',
                'can_enroll': true,
                'seats_available': 30,
              });
              return _response(schedules.single, status: 201);
            }
            return _response(schedules);
          }
          if (path.endsWith('/lessons')) return _response([]);
          if (request.method == 'POST') {
            if (request.headers['content-type']!.startsWith('multipart/')) {
              final fields = {
                for (final match in RegExp(
                  r'name="([^"]+)"\r\n\r\n([^\r]*)',
                ).allMatches(request.body))
                  match.group(1)!: match.group(2)!,
              };
              course['duration_months'] = int.parse(fields['duration_months']!);
              course['is_active'] = fields['is_active'] == '1';
            } else {
              course.addAll(jsonDecode(request.body) as Map<String, dynamic>);
            }
            return _response(course);
          }
          return _response([course]);
        }),
      );
    },
  );
}
