import 'package:enrollment_sys_app/widgets/paginated_list.dart';
import 'package:enrollment_sys_app/widgets/pagination_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(List<int> items, {Object? resetKey, bool khmer = false}) =>
    MaterialApp(
      locale: Locale(khmer ? 'km' : 'en'),
      supportedLocales: const [Locale('en'), Locale('km')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(
        body: SingleChildScrollView(
          child: PaginatedList(
            items: items,
            resetKey: resetKey,
            itemBuilder: (context, item) => Text('Record $item'),
          ),
        ),
      ),
    );

void main() {
  final eleven = List.generate(11, (index) => index + 1);

  testWidgets(
    'pages contain ten records and disable navigation at boundaries',
    (tester) async {
      await tester.pumpWidget(_app(eleven));
      await tester.pumpAndSettle();
      expect(find.text('Record 10'), findsOneWidget);
      expect(find.text('Record 11'), findsNothing);
      expect(find.widgetWithText(OutlinedButton, '2'), findsOneWidget);
      expect(
        tester
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Previous'),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.widgetWithText(OutlinedButton, 'Next'));
      await tester.pumpAndSettle();
      expect(find.text('Record 1'), findsNothing);
      expect(find.text('Record 11'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, '1'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, '2'), findsNothing);
      expect(
        tester
            .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Next'))
            .onPressed,
        isNull,
      );
      await tester.tap(find.widgetWithText(OutlinedButton, 'Previous'));
      await tester.pumpAndSettle();
      expect(find.text('Record 1'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, '2'), findsOneWidget);
    },
  );

  testWidgets(
    'changing a filter resets the page even when the count is unchanged',
    (tester) async {
      await tester.pumpWidget(_app(eleven, resetKey: 'all'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Next'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        _app(List.generate(11, (i) => 100 + i), resetKey: 'filtered'),
      );
      await tester.pumpAndSettle();
      expect(find.widgetWithText(OutlinedButton, '2'), findsOneWidget);
      expect(find.text('Record 100'), findsOneWidget);
    },
  );

  testWidgets(
    'removing the last record on the final page shows the previous page',
    (tester) async {
      await tester.pumpWidget(_app(eleven));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Next'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(_app(eleven.take(10).toList()));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(OutlinedButton, '2'), findsNothing);
      expect(find.text('Record 1'), findsOneWidget);
      await tester.pumpWidget(_app([]));
      await tester.pumpAndSettle();
      expect(find.byType(PaginationControls), findsNothing);
    },
  );

  testWidgets('Khmer controls fit a narrow screen with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(_app(eleven, khmer: true));
    await tester.pumpAndSettle();
    expect(find.text('មុន'), findsOneWidget);
    expect(find.text('បន្ទាប់'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
