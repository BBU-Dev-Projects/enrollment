import 'dart:typed_data';

import 'package:enrollment_sys_app/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('people without photos use the default avatar', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: UserAvatar(name: '  Sok   Dara  ', url: ''),
        ),
      ),
    );
    expect(find.byType(Image), findsOneWidget);
    final defaultImage = find.byWidgetPredicate(
      (widget) => widget is Image && widget.image is AssetImage,
    );
    expect(defaultImage, findsOneWidget);
    expect(
      (tester.widget<Image>(defaultImage).image as AssetImage).assetName,
      UserAvatar.defaultAsset,
    );
    expect(find.text('SD'), findsNothing);
  });

  testWidgets('role and gender choose the matching default avatar', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: UserAvatar(name: 'Sok Dara', role: 'teacher', gender: 'female'),
        ),
      ),
    );
    final image = tester.widget<Image>(find.byType(Image));
    expect(
      (image.image as AssetImage).assetName,
      'assets/images/avatars/teacher_female.png',
    );
  });

  testWidgets('unreadable photos fall back to the default avatar', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UserAvatar(
            name: 'Sok Dara',
            bytes: Uint8List.fromList([1, 2, 3]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final defaultImage = find.byWidgetPredicate(
      (widget) => widget is Image && widget.image is AssetImage,
    );
    expect(defaultImage, findsOneWidget);
    expect(
      (tester.widget<Image>(defaultImage).image as AssetImage).assetName,
      UserAvatar.defaultAsset,
    );
    expect(tester.takeException(), isNull);
  });
}
