import 'dart:typed_data';

import 'package:enrollment_sys_app/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('people without photos use first and last initials', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: UserAvatar(name: '  Sok   Dara  ', url: ''),
        ),
      ),
    );
    expect(find.text('SD'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('unreadable photos fall back to initials', (tester) async {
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
    expect(find.text('SD'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
