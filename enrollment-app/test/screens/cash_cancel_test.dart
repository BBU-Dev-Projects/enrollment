import 'dart:convert';

import 'package:enrollment_sys_app/core/app_theme.dart';
import 'package:enrollment_sys_app/models/enrollment.dart';
import 'package:enrollment_sys_app/screens/student/payment_history_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('pending cash can be cancelled to choose another method', (
    tester,
  ) async {
    final enrollment = Enrollment.fromJson({
      'id': 1,
      'status': 'pending',
      'course': {'id': 1, 'title': 'Basic Of Programming', 'fee': 250},
      'payments': [
        {
          'id': 3,
          'enrollment_id': 1,
          'amount': 250,
          'payment_method': 'cash',
          'status': 'pending',
        },
        {
          'id': 2,
          'enrollment_id': 1,
          'amount': 250,
          'payment_method': 'aba_payway',
          'status': 'rejected',
          'gateway_status': 'FAILED',
        },
      ],
    });
    String? called;
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          PaymentHistoryScreen(enrollment: enrollment),
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        // A failed ABA attempt is not shown as rejected by the school.
        expect(find.text('Not completed'), findsOneWidget);
        expect(find.text('Rejected'), findsNothing);

        await tester.tap(find.byKey(const ValueKey('cancel-cash-3')));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Cancel payment'));
        await tester.pumpAndSettle();

        expect(called, 'POST /api/payments/3/cancel');
        expect(find.byType(PaymentHistoryScreen), findsNothing);
        expect(
          find.text(
            'Cash payment cancelled. You can choose another payment method.',
          ),
          findsOneWidget,
        );
      },
      () => MockClient((request) async {
        called = '${request.method} ${request.url.path}';
        return http.Response(
          jsonEncode({
            'message':
                'Cash payment cancelled. You can choose another payment method.',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
  });
}
