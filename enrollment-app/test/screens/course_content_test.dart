import 'dart:convert';
import 'dart:typed_data';

import 'package:enrollment_sys_app/core/app_theme.dart';
import 'package:enrollment_sys_app/models/course.dart';
import 'package:enrollment_sys_app/models/user.dart';
import 'package:enrollment_sys_app/providers/auth_provider.dart';
import 'package:enrollment_sys_app/providers/enrollments_provider.dart';
import 'package:enrollment_sys_app/providers/manage_courses_provider.dart';
import 'package:enrollment_sys_app/screens/admin/course_content_screen.dart';
import 'package:enrollment_sys_app/screens/admin/manage_courses_screen.dart';
import 'package:enrollment_sys_app/screens/admin/manage_schedules_screen.dart';
import 'package:enrollment_sys_app/screens/admin/schedule_form_screen.dart';
import 'package:enrollment_sys_app/screens/student/course_detail_screen.dart';
import 'package:enrollment_sys_app/screens/student/course_materials_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

const _lessons = [
  {
    'id': 1,
    'position': 1,
    'title': 'HTML basics',
    'summary': 'Tags and structure.',
    'materials': [
      {
        'id': 1,
        'type': 'file',
        'title': 'Slides',
        'extension': 'pdf',
        'size': 1536000,
      },
      {
        'id': 2,
        'type': 'link',
        'title': 'Recording',
        'link_host': 'youtube.com',
      },
    ],
  },
];

const _course = <String, dynamic>{
  'id': 1,
  'title': 'Web Design',
  'category': 'computer',
  'level': 'Beginner',
  'fee': 120,
  'duration_months': 3,
  'learning_outcomes': ['Build a web page', 'Style it with CSS'],
  'included_items': ['Textbook', 'Practice sessions'],
  'preview_video_url': 'https://youtube.com/watch?v=preview',
  'has_certificate': true,
  'lessons_count': 1,
  'materials_count': 2,
  'lessons': _lessons,
  'schedules': [],
};

class _Auth extends AuthProvider {
  @override
  User get user =>
      User(id: 2, name: 'Dara', email: 'dara@example.com', role: 'student');
}

final class _Worksheet extends PlatformFile {
  final Uint8List bytes = Uint8List.fromList(utf8.encode('%PDF-1.4 worksheet'));

  @override
  String get name => 'worksheet.pdf';
  @override
  Uri get uri => Uri.dataFromBytes(bytes, mimeType: 'application/pdf');
  @override
  XFile get xFile => XFile.fromData(bytes, name: name);
  @override
  int lengthSync() => bytes.length;
  @override
  Future<int?> length() async => bytes.length;
  @override
  Future<Uint8List> readAsBytes() async => bytes;
  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(bytes);
}

class _Picker extends FilePickerPlatform {
  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => _Worksheet();
}

Widget _app(Widget home, {EnrollmentsProvider? enrollments}) => MultiProvider(
  providers: [
    ChangeNotifierProvider<AuthProvider>(create: (_) => _Auth()),
    ChangeNotifierProvider(create: (_) => enrollments ?? EnrollmentsProvider()),
    ChangeNotifierProvider(create: (_) => ManageCoursesProvider()),
  ],
  child: MaterialApp(
    theme: AppTheme.light,
    supportedLocales: const [Locale('en'), Locale('km')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: home,
  ),
);

http.Response _json(Object data, [int status = 200]) => http.Response(
  jsonEncode(data),
  status,
  headers: {'content-type': 'application/json'},
);

void main() {
  testWidgets(
    'course setup uploads a worksheet and saves details before class setup',
    (tester) async {
      final originalPicker = FilePickerPlatform.instance;
      FilePickerPlatform.instance = _Picker();
      addTearDown(() => FilePickerPlatform.instance = originalPicker);
      final lessons = <Map<String, dynamic>>[];
      String? uploaded;
      Map<String, dynamic>? details;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            _app(
              CourseContentScreen(
                course: Course.fromJson(_course),
                courseSetup: true,
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('add-lesson')));
          await tester.pumpAndSettle();
          await tester.enterText(
            find.widgetWithText(TextFormField, 'Lesson title'),
            'Introduction',
          );
          await tester.tap(find.widgetWithText(FilledButton, 'Add'));
          await tester.pumpAndSettle();
          final addFile = find.widgetWithText(TextButton, 'Add file');
          await tester.ensureVisible(addFile);
          await tester.pumpAndSettle();
          await tester.tap(addFile);
          await tester.pumpAndSettle();
          expect(find.text('worksheet.pdf'), findsOneWidget);
          await tester.tap(find.widgetWithText(FilledButton, 'Upload'));
          await tester.pumpAndSettle();
          expect(uploaded, contains('filename="worksheet.pdf"'));
          expect(uploaded, contains('%PDF-1.4 worksheet'));
          expect(find.text('worksheet'), findsOneWidget);
          final inclusions = find.widgetWithText(
            TextFormField,
            "What's included",
          );
          await tester.ensureVisible(inclusions);
          await tester.enterText(inclusions, 'Class worksheets');
          FocusManager.instance.primaryFocus?.unfocus();
          ScaffoldMessenger.of(
            tester.element(find.byType(CourseContentScreen)),
          ).clearSnackBars();
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Next: class schedule'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Next: class schedule'));
          await tester.pumpAndSettle();
          expect(details?['included_items'], ['Class worksheets']);
          expect(find.byType(ScheduleFormScreen), findsOneWidget);
          await tester.pageBack();
          await tester.pumpAndSettle();
          expect(find.byType(ManageSchedulesScreen), findsOneWidget);
          await tester.tap(
            find.widgetWithText(OutlinedButton, 'Lessons & materials'),
          );
          await tester.pumpAndSettle();
          expect(find.byType(CourseContentScreen), findsOneWidget);
          expect(find.text('worksheet'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
        () => MockClient((request) async {
          if (request.url.path.endsWith('/lessons')) {
            if (request.method == 'POST') {
              lessons.add({
                'id': 5,
                'position': 1,
                ...jsonDecode(request.body) as Map<String, dynamic>,
                'materials': [],
              });
              return _json({'data': lessons.single}, 201);
            }
            return _json({'data': lessons});
          }
          if (request.method == 'POST' &&
              request.url.path.endsWith('/materials')) {
            uploaded = request.body;
            final material = {
              'id': 6,
              'type': 'file',
              'title': 'worksheet',
              'extension': 'pdf',
              'size': 18,
            };
            (lessons.single['materials'] as List).add(material);
            return _json({'data': material}, 201);
          }
          if (request.method == 'POST' &&
              request.url.path.endsWith('/courses/1')) {
            details = jsonDecode(request.body) as Map<String, dynamic>;
            return _json({
              'data': {..._course, ...details!},
            });
          }
          return _json({'data': []});
        }),
      );
    },
  );

  testWidgets('existing courses expose a visible materials editor button', (
    tester,
  ) async {
    await http.runWithClient(
      () async {
        await tester.pumpWidget(_app(const ManageCoursesScreen()));
        await tester.pumpAndSettle();
        final materials = find.widgetWithText(
          OutlinedButton,
          'Lessons & materials',
        );
        await tester.ensureVisible(materials);
        await tester.tap(materials);
        await tester.pumpAndSettle();
        expect(find.byType(CourseContentScreen), findsOneWidget);
        expect(find.byKey(const ValueKey('add-lesson')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
      () => MockClient(
        (request) async => _json({
          'data': request.url.path.endsWith('/lessons') ? [] : [_course],
        }),
      ),
    );
  });

  test('course JSON carries outcomes, counts, and a locked outline', () {
    final course = Course.fromJson(_course);

    expect(course.learningOutcomes, ['Build a web page', 'Style it with CSS']);
    expect(course.includedItems, ['Textbook', 'Practice sessions']);
    expect(course.hasCertificate, isTrue);
    expect(course.lessons.single.materials, hasLength(2));
    final slides = course.lessons.single.materials.first;
    expect(slides.detail, 'PDF · 1.5 MB');
    expect(slides.isUnlocked, isFalse);
    expect(course.lessons.single.materials.last.isVideoLink, isTrue);
  });

  testWidgets('course page sells the content and keeps materials locked', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await http.runWithClient(() async {
      await tester.pumpWidget(
        _app(CourseDetailScreen(course: Course.fromJson(_course))),
      );
      await tester.pumpAndSettle();

      expect(find.text("What's included"), findsOneWidget);
      expect(find.text('Textbook'), findsOneWidget);
      expect(find.text('Practice sessions'), findsOneWidget);
      expect(find.text('Taught in class by a teacher'), findsNothing);
      expect(find.text('2 files and videos'), findsNothing);
      expect(find.text('Certificate of completion'), findsOneWidget);
      expect(find.text('Style it with CSS'), findsOneWidget);
      expect(find.text('Preview'), findsOneWidget);
      expect(find.text('HTML basics'), findsOneWidget);
      expect(find.text('Materials unlock after approval.'), findsOneWidget);
      expect(find.text('Open class materials'), findsNothing);

      await tester.tap(find.text('HTML basics'));
      await tester.pumpAndSettle();
      expect(find.text('Slides'), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline_rounded), findsWidgets);
      expect(tester.takeException(), isNull);
    }, () => MockClient((_) async => _json({'data': _course})));
  });

  testWidgets('an approved student can open class materials', (tester) async {
    tester.view.physicalSize = const Size(430, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    final enrollments = EnrollmentsProvider();
    final unlocked = [
      {
        ..._lessons.single,
        'materials': [
          {
            ...(_lessons.single['materials'] as List).first as Map,
            'download_url': 'https://example.com/materials/1?signature=x',
          },
        ],
      },
    ];
    await http.runWithClient(
      () async {
        await enrollments.load();
        await tester.pumpWidget(
          _app(
            CourseDetailScreen(course: Course.fromJson(_course)),
            enrollments: enrollments,
          ),
        );
        await tester.pumpAndSettle();
        // No second outline on the course page once paid.
        expect(find.text('HTML basics'), findsNothing);
        await tester.tap(find.text('Open class materials'));
        await tester.pumpAndSettle();

        expect(find.byType(CourseMaterialsScreen), findsOneWidget);
        expect(find.text('1 lesson · 1 material'), findsOneWidget);
        expect(find.text('Slides'), findsOneWidget);
        expect(find.byIcon(Icons.download_rounded), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
      () => MockClient((request) async {
        final path = request.url.path.replaceFirst('/api', '');
        return switch (path) {
          '/enrollments' => _json({
            'data': [
              {'id': 9, 'status': 'approved', 'course': _course},
            ],
          }),
          '/courses/1/materials' => _json({'data': unlocked}),
          _ => _json({'data': _course}),
        };
      }),
    );
  });

  testWidgets('locked materials explain how to unlock them', (tester) async {
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          _app(CourseMaterialsScreen(course: Course.fromJson(_course))),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Class materials unlock after your enrollment is approved.',
          ),
          findsOneWidget,
        );
      },
      () => MockClient(
        (_) async => _json({
          'message':
              'Class materials unlock after your enrollment is approved.',
        }, 403),
      ),
    );
  });

  testWidgets('admins describe the course and build its outline', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    final requests = <String, Map<String, dynamic>>{};
    final lessons = <Map<String, dynamic>>[];
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          _app(CourseContentScreen(course: Course.fromJson(_course))),
        );
        await tester.pumpAndSettle();
        expect(find.text('No lessons yet'), findsOneWidget);

        // Outcomes are edited one per line; blank lines are ignored.
        await tester.enterText(
          find.widgetWithText(TextFormField, "What you'll learn"),
          'Build a web page\n\n  Publish it online ',
        );
        await tester.tap(find.byType(Switch));
        await tester.ensureVisible(find.text('Save details'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save details'));
        await tester.pumpAndSettle();
        expect(requests['POST /admin/courses/1'], {
          'learning_outcomes': ['Build a web page', 'Publish it online'],
          'included_items': ['Textbook', 'Practice sessions'],
          'preview_video_url': 'https://youtube.com/watch?v=preview',
          'has_certificate': false,
        });
        expect(find.text('Course details saved.'), findsOneWidget);

        await tester.ensureVisible(find.byKey(const ValueKey('add-lesson')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('add-lesson')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Lesson title'),
          'Week 1: HTML',
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Add'));
        await tester.pumpAndSettle();
        expect(requests['POST /admin/courses/1/lessons'], {
          'title': 'Week 1: HTML',
          'summary': null,
        });
        expect(find.text('Week 1: HTML'), findsOneWidget);

        await tester.ensureVisible(find.text('Add video or link'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Add video or link'));
        await tester.pumpAndSettle();
        final fields = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextFormField),
        );
        await tester.enterText(fields.first, 'Recording');
        await tester.enterText(fields.last, 'not a link');
        await tester.tap(find.widgetWithText(FilledButton, 'Add'));
        await tester.pumpAndSettle();
        expect(
          find.text('Enter a link starting with https://'),
          findsOneWidget,
        );
        await tester.enterText(fields.last, 'https://youtu.be/abc');
        await tester.tap(find.widgetWithText(FilledButton, 'Add'));
        await tester.pumpAndSettle();
        expect(requests['POST /admin/lessons/5/materials'], {
          'type': 'link',
          'title': 'Recording',
          'url': 'https://youtu.be/abc',
        });
        expect(find.text('Recording'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
      () => MockClient((request) async {
        final path = request.url.path.replaceFirst('/api', '');
        if (request.method == 'POST') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          requests['POST $path'] = body;
          if (path == '/admin/courses/1/lessons') {
            lessons.add({'id': 5, 'position': 1, ...body, 'materials': []});
            return _json({'data': lessons.last}, 201);
          }
          if (path == '/admin/lessons/5/materials') {
            final material = {'id': 7, ...body, 'link_host': 'youtu.be'};
            (lessons.single['materials'] as List).add(material);
            return _json({'data': material}, 201);
          }
          return _json({'data': _course});
        }
        return _json({'data': lessons});
      }),
    );
  });

  testWidgets('course benefits can be added, edited, read and removed', (
    tester,
  ) async {
    final course = <String, dynamic>{..._course, 'included_items': <String>[]};
    await http.runWithClient(
      () async {
        Future<void> save() async {
          final button = find.widgetWithText(FilledButton, 'Save details');
          await tester.ensureVisible(button);
          await tester.pumpAndSettle();
          await tester.tap(button);
          await tester.pumpAndSettle();
        }

        await tester.pumpWidget(
          _app(CourseContentScreen(course: Course.fromJson(course))),
        );
        await tester.pumpAndSettle();
        final field = find.widgetWithText(TextFormField, "What's included");
        await tester.ensureVisible(field);
        await tester.enterText(field, '  Textbook\n\n Practice sessions  ');
        await save();
        expect(course['included_items'], ['Textbook', 'Practice sessions']);

        await tester.ensureVisible(field);
        await tester.enterText(field, 'Workbook');
        await save();
        expect(course['included_items'], ['Workbook']);

        await tester.pumpWidget(
          _app(CourseDetailScreen(course: Course.fromJson(course))),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Workbook'),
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
        expect(find.text('Workbook'), findsOneWidget);
        expect(find.text('Textbook'), findsNothing);
        expect(find.text('Practice sessions'), findsNothing);
        expect(find.text('Taught in class by a teacher'), findsNothing);

        await tester.pumpWidget(
          _app(CourseContentScreen(course: Course.fromJson(course))),
        );
        await tester.pumpAndSettle();
        final reopened = find.widgetWithText(TextFormField, "What's included");
        expect(
          tester.widget<TextFormField>(reopened).controller!.text,
          'Workbook',
        );
        await tester.ensureVisible(reopened);
        await tester.enterText(reopened, '');
        await save();
        expect(course['included_items'], isEmpty);
        expect(course['duration_months'], 3);
        expect(tester.takeException(), isNull);
      },
      () => MockClient((request) async {
        final path = request.url.path;
        if (request.method == 'POST' && path.endsWith('/admin/courses/1')) {
          course.addAll(jsonDecode(request.body) as Map<String, dynamic>);
          return _json({'data': course});
        }
        return _json({'data': path.endsWith('/lessons') ? _lessons : course});
      }),
    );
  });
}
