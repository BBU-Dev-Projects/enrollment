import 'dart:convert';

import 'package:enrollment_sys_app/core/app_theme.dart';
import 'package:enrollment_sys_app/models/payway_session.dart';
import 'package:enrollment_sys_app/screens/student/payway_checkout_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// 1x1 transparent PNG.
const _png =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';

Map<String, dynamic> _session(String status) => {
  'payment': {
    'id': 5,
    'enrollment_id': 1,
    'amount': 250,
    'payment_method': 'aba_payway',
    'status': status,
    'gateway_transaction_id': 'ABC12345678901234567',
  },
  'qr_string': '000201',
  'qr_image': status == 'pending' ? _png : null,
  'aba_deeplink': status == 'pending'
      ? 'abamobilebank://ababank.com?type=payway'
      : null,
  'expires_at': DateTime.now()
      .add(const Duration(minutes: 15))
      .toIso8601String(),
};

void main() {
  testWidgets('the KHQR is shown and the page confirms payment by itself', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    var status = 'pending';
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<bool>(
                      builder: (_) => PayWayCheckoutScreen(
                        session: PayWaySession.fromJson(_session('pending')),
                      ),
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        // The waiting spinner never settles, so step time explicitly.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byKey(const ValueKey('payway-qr')), findsOneWidget);
        expect(find.text('KHQR'), findsOneWidget);
        expect(find.textContaining('Expires in'), findsOneWidget);
        // Checked automatically, so no manual button beside the QR.
        expect(find.byKey(const ValueKey('check-status')), findsNothing);
        expect(find.byKey(const ValueKey('cancel-payway')), findsNothing);
        expect(find.text('Open ABA Mobile'), findsNothing);

        status = 'verified';
        await tester.pump(const Duration(seconds: 6));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('Payment confirmed'), findsOneWidget);
        expect(find.byKey(const ValueKey('payway-qr')), findsNothing);
        // A success popup animates in once.
        expect(find.byKey(const ValueKey('payment-success')), findsOneWidget);
        expect(find.text('Payment successful'), findsOneWidget);
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('payment-success')), findsNothing);
        expect(find.byType(PayWayCheckoutScreen), findsNothing);
        expect(find.text('open'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      },
      () => MockClient(
        (_) async => http.Response(
          jsonEncode({'data': _session(status)}),
          200,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );
  });
}
