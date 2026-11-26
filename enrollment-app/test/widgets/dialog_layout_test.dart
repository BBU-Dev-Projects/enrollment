import 'package:enrollment_sys_app/core/app_theme.dart';
import 'package:enrollment_sys_app/models/course_category.dart';
import 'package:enrollment_sys_app/models/course.dart';
import 'package:enrollment_sys_app/models/schedule.dart';
import 'package:enrollment_sys_app/providers/language_provider.dart';
import 'package:enrollment_sys_app/screens/admin/category_form_dialog.dart';
import 'package:enrollment_sys_app/widgets/confirmation_dialog.dart';
import 'package:enrollment_sys_app/widgets/enrollment_confirmation_dialog.dart';
import 'package:enrollment_sys_app/widgets/note_dialog.dart';
import 'package:enrollment_sys_app/widgets/language_switch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  for (final size in const [Size(320, 568), Size(844, 390)]) {
    testWidgets('language sheet scrolls with large Khmer text at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => LanguageProvider(),
          child: MaterialApp(
            theme: AppTheme.light,
            locale: const Locale('km'),
            supportedLocales: const [Locale('km')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => showLanguageSheet(context),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.widgetWithText(ListTile, 'English'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final khmer = find.widgetWithText(ListTile, 'ខ្មែរ');
      await tester.ensureVisible(khmer);
      await tester.pumpAndSettle();
      await tester.tap(khmer);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in const [
    Size(320, 568),
    Size(430, 932),
    Size(844, 390),
    Size(1024, 768),
  ]) {
    for (final scale in [1.0, 2.0]) {
      for (final mode in [
        'confirmation',
        'note',
        'category create',
        'category edit',
        'enrollment',
      ]) {
        testWidgets('$mode dialog fits text scale $scale and keyboard at $size', (
          tester,
        ) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetViewInsets);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              locale: const Locale('km'),
              supportedLocales: const [Locale('km')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: Builder(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () {
                      if (mode == 'enrollment') {
                        showEnrollmentConfirmationDialog(
                          context,
                          course: const Course(
                            id: 1,
                            title:
                                'Internet Networking course with practical classes',
                            description: '',
                            category: 'computer',
                            level: 'Beginner',
                            fee: 23,
                            durationMonths: 2,
                          ),
                          schedule: const Schedule(
                            id: 1,
                            courseId: 1,
                            teacherName: 'Walkthrough Teacher',
                            roomNumber: 'Walkthrough A101',
                            shift: 'morning',
                            days: [
                              'Mon',
                              'Tue',
                              'Wed',
                              'Thu',
                              'Fri',
                              'Sat',
                              'Sun',
                            ],
                            startTime: '07:30',
                            endTime: '09:00',
                            maxCapacity: 20,
                            seatsTaken: 0,
                            seatsAvailable: 20,
                            isFull: false,
                            startDate: '2026-11-25',
                            endDate: '2027-01-25',
                          ),
                        );
                      } else if (mode.startsWith('category')) {
                        showCategoryFormDialog(
                          context,
                          category: mode == 'category edit'
                              ? const CourseCategory(
                                  id: 1,
                                  name: 'Mathematics',
                                  slug: 'mathematics',
                                )
                              : null,
                        );
                      } else if (mode == 'note') {
                        showNoteDialog(
                          context,
                          title: 'បដិសេធការចុះឈ្មោះ',
                          label: 'មូលហេតុសម្រាប់សិស្ស',
                          confirmLabel: 'បដិសេធការចុះឈ្មោះ',
                          required: true,
                        );
                      } else {
                        showConfirmationDialog(
                          context,
                          title: 'បដិសេធការចុះឈ្មោះ',
                          message: 'តើអ្នកចង់បដិសេធការចុះឈ្មោះនេះមែនទេ?',
                          confirmLabel: 'បដិសេធការចុះឈ្មោះ',
                        );
                      }
                    },
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          );
          await tester.tap(find.text('Open'));
          await tester.pumpAndSettle();
          final surface = find
              .descendant(
                of: find.byType(Dialog),
                matching: find.byType(Material),
              )
              .first;
          final bounds = tester.getRect(surface);
          expect(
            bounds.width,
            closeTo(size.width < 528 ? size.width - 48 : 480, 1),
          );
          expect(bounds.center.dx, closeTo(size.width / 2, 1));
          final cancel = find.byType(OutlinedButton);
          final confirm = find.byType(FilledButton);
          expect(tester.getSize(cancel), tester.getSize(confirm));
          if (mode != 'confirmation') {
            tester.view.viewInsets = FakeViewPadding(
              bottom: size.height < 500 ? 160 : 260,
            );
            await tester.pumpAndSettle();
          }
          expect(tester.takeException(), isNull);
          await tester.ensureVisible(confirm);
          await tester.pumpAndSettle();
          expect(
            tester.getRect(confirm).bottom,
            lessThanOrEqualTo(size.height - tester.view.viewInsets.bottom),
          );
          expect(tester.takeException(), isNull);
          await tester.ensureVisible(cancel);
          await tester.tap(cancel);
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsNothing);
        });
      }
    }
  }
}
