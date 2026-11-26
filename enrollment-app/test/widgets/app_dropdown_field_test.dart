import 'package:enrollment_sys_app/core/app_theme.dart';
import 'package:enrollment_sys_app/widgets/app_dropdown_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final width in [320.0, 430.0, 1024.0]) {
    testWidgets('dropdown stays within its field at $width points', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      int? selected;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light.copyWith(platform: TargetPlatform.iOS),
          locale: const Locale('km'),
          supportedLocales: const [Locale('km')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: SizedBox(
                    width: 460,
                    child: AppDropdownField<int>(
                      initialValue: 1,
                      decoration: const InputDecoration(
                        labelText: 'គ្រូបង្រៀន',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      items: [
                        for (var i = 1; i <= 20; i++)
                          DropdownMenuItem(
                            value: i,
                            child: Text(
                              'គ្រូបង្រៀនដែលមានឈ្មោះវែងសម្រាប់ថ្នាក់រៀន $i',
                            ),
                          ),
                      ],
                      onChanged: (value) => selected = value,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final field = find.byType(DropdownButtonFormField<int>);
      final fieldRect = tester.getRect(field);
      await tester.tap(field);
      await tester.pumpAndSettle();
      final menu = find.byType(ListView).last;
      final menuRect = tester.getRect(menu);
      expect(menuRect.left, closeTo(fieldRect.left, 1));
      expect(menuRect.width, closeTo(fieldRect.width, 1));
      expect(menuRect.height, lessThanOrEqualTo(300));
      expect(menuRect.top, greaterThanOrEqualTo(0));
      expect(menuRect.bottom, lessThanOrEqualTo(740));
      expect(tester.takeException(), isNull);
      final last = find.descendant(
        of: menu,
        matching: find.text('គ្រូបង្រៀនដែលមានឈ្មោះវែងសម្រាប់ថ្នាក់រៀន 20'),
      );
      await tester.scrollUntilVisible(
        last,
        200,
        scrollable: find.descendant(
          of: menu,
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(last);
      await tester.pumpAndSettle();
      expect(selected, 20);
      expect(find.byType(ListView), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
