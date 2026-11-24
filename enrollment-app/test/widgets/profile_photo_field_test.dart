import 'dart:ui';

import 'package:enrollment_sys_app/core/app_theme.dart';
import 'package:enrollment_sys_app/widgets/profile_photo_field.dart';
import 'package:enrollment_sys_app/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('photo control is centered and reveals editing on hover', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: ProfilePhotoField(name: 'Sok Dara', onChanged: (_, _) {}),
          ),
        ),
      ),
    );
    expect(tester.getCenter(find.byType(UserAvatar)).dx, closeTo(160, 1));
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
    expect(find.byKey(const ValueKey('photo-edit-overlay')), findsNothing);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.byType(UserAvatar)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const ValueKey('photo-edit-overlay')), findsOneWidget);
    expect(find.text('Add photo'), findsOneWidget);

    await mouse.moveTo(const Offset(1, 1));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('photo-edit-overlay')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saving disables photo editing', (tester) async {
    var changed = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: ProfilePhotoField(
            name: 'Sok Dara',
            enabled: false,
            onChanged: (_, _) => changed = true,
          ),
        ),
      ),
    );
    expect(tester.widget<InkWell>(find.byType(InkWell)).onTap, isNull);
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
    await tester.tap(find.byType(UserAvatar));
    await tester.pumpAndSettle();
    expect(changed, isFalse);
    expect(tester.takeException(), isNull);
  });
}
