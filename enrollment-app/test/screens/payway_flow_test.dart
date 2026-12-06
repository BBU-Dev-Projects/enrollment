import 'dart:convert';

import 'package:enrollment_sys_app/core/app_theme.dart';
import 'package:enrollment_sys_app/models/enrollment.dart';
import 'package:enrollment_sys_app/models/payment.dart';
import 'package:enrollment_sys_app/models/payway_session.dart';
import 'package:enrollment_sys_app/screens/student/pay_screen.dart';
import 'package:enrollment_sys_app/screens/student/payment_history_screen.dart';
import 'package:enrollment_sys_app/screens/student/payway_checkout_screen.dart';
import 'package:enrollment_sys_app/widgets/app_dropdown_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _enrollment = Enrollment(
  id: 1,
  status: 'pending',
  paymentSummary: PaymentSummary(
    fee: 100,
    verified: 0,
    pending: 0,
    remaining: 100,
    isFullyPaid: false,
  ),
);
const _payment = Payment(
  id: 5,
  enrollmentId: 1,
  amount: 100,
  method: 'aba_payway',
  status: 'pending',
);

Widget _app(Widget screen) => MaterialApp(theme: AppTheme.light, home: screen);
http.Response _response(Object data, {int status = 200}) =>
    http.Response(jsonEncode({'data': data}), status);
Map<String, dynamic> _session(String status) => {
  'payment': {
    'id': 5,
    'enrollment_id': 1,
    'amount': 100,
    'payment_method': 'aba_payway',
    'status': status,
  },
  'checkout_url': status == 'pending'
      ? 'https://checkout-sandbox.payway.com.kh/checkout/test'
      : null,
  'aba_deeplink': null,
};

void main() {
  testWidgets('history continues the pending payment from its card', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final enrollment = Enrollment.fromJson({
      'id': 1,
      'status': 'pending',
      'course': {'id': 1, 'title': 'SQL Fundamentals', 'fee': 180},
      'payments': [
        {..._session('verified')['payment'] as Map<String, dynamic>, 'id': 3},
        _session('pending')['payment'],
      ],
    });
    String? requested;
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          _app(PaymentHistoryScreen(enrollment: enrollment)),
        );
        await tester.pumpAndSettle();
        final button = find.widgetWithText(FilledButton, 'Continue payment');
        final title = find.text('SQL Fundamentals');
        expect(button, findsOneWidget);
        expect(
          tester.getRect(button).top,
          greaterThan(tester.getRect(title).bottom),
        );
        expect(tester.getRect(button).overlaps(tester.getRect(title)), isFalse);
        expect(find.text('Continue or check payment'), findsNothing);
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(requested, '/api/payments/5/payway/session');
        expect(find.text('Awaiting payment'), findsOneWidget);
        expect(
          find.widgetWithText(TextButton, 'Cancel payment'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
      () => MockClient((request) async {
        requested = request.url.path;
        return _response(_session('pending'));
      }),
    );
  });

  testWidgets(
    'students see only Cash and PayWay and can record cash without a receipt',
    (tester) async {
      String? submitted;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            _app(const PayScreen(enrollment: _enrollment)),
          );
          await tester.pumpAndSettle();
          final method = tester.widget<AppDropdownField<String>>(
            find.byType(AppDropdownField<String>),
          );
          expect(method.initialValue, 'cash');
          expect(method.items.map((item) => item.value), [
            'cash',
            'aba_payway',
          ]);
          expect(method.items.last.enabled, isFalse);
          expect(find.text('Attach your receipt'), findsNothing);
          await tester.ensureVisible(find.text('Pay at school'));
          await tester.tap(find.text('Pay at school'));
          await tester.pumpAndSettle();
          expect(submitted, contains('name="payment_method"\r\n\r\ncash'));
          expect(submitted, isNot(contains('receipt_image')));
          expect(tester.takeException(), isNull);
        },
        () => MockClient((request) async {
          if (request.method == 'POST') {
            submitted = request.body;
            return http.Response('{"message":"Cash payment recorded."}', 201);
          }
          return _response({'cash': true, 'aba_payway': false});
        }),
      );
    },
  );

  testWidgets(
    'PayWay starts checkout and displays paid only after a server check',
    (tester) async {
      Map<String, dynamic>? submitted;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            _app(const PayScreen(enrollment: _enrollment)),
          );
          await tester.pumpAndSettle();
          await tester.ensureVisible(
            find.byType(DropdownButtonFormField<String>),
          );
          await tester.tap(find.byType(DropdownButtonFormField<String>));
          await tester.pumpAndSettle();
          await tester.tap(find.text('ABA').last);
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Continue to ABA'));
          await tester.tap(find.text('Continue to ABA'));
          await tester.pumpAndSettle();
          expect(submitted?['amount'], '100.00');
          expect(find.text('Awaiting payment'), findsOneWidget);
          expect(find.text('Payment confirmed'), findsNothing);
          await tester.ensureVisible(find.text('Check status'));
          await tester.tap(find.text('Check status'));
          await tester.pumpAndSettle();
          expect(find.text('Payment confirmed'), findsOneWidget);
          expect(find.text('Open PayWay checkout'), findsNothing);
          expect(tester.takeException(), isNull);
        },
        () => MockClient((request) async {
          if (request.url.path.endsWith('/options')) {
            return _response({'cash': true, 'aba_payway': true});
          }
          if (request.url.path.endsWith('/check')) {
            return _response(_session('verified'));
          }
          submitted = jsonDecode(request.body) as Map<String, dynamic>;
          return _response(_session('pending'), status: 201);
        }),
      );
    },
  );

  testWidgets(
    'opening checkout does not confirm payment and returning to the app checks the server',
    (tester) async {
      var opened = false;
      var checks = 0;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            _app(
              PayWayCheckoutScreen(
                session: const PayWaySession(
                  payment: _payment,
                  checkoutUrl:
                      'https://checkout-sandbox.payway.com.kh/checkout/test',
                ),
                openUrl: (_) async {
                  opened = true;
                  return true;
                },
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Open PayWay checkout'));
          await tester.pumpAndSettle();
          expect(opened, isTrue);
          expect(find.text('Awaiting payment'), findsOneWidget);
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.paused,
          );
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
          await tester.pumpAndSettle();
          expect(checks, 1);
          expect(find.text('Payment confirmed'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
        () => MockClient((request) async {
          checks++;
          return _response(_session('verified'));
        }),
      );
    },
  );

  testWidgets('checkout refuses links outside PayWay', (tester) async {
    var opened = false;
    await tester.pumpWidget(
      _app(
        PayWayCheckoutScreen(
          session: const PayWaySession(
            payment: _payment,
            checkoutUrl: 'https://example.com/payment',
          ),
          openUrl: (_) async {
            opened = true;
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open PayWay checkout'));
    await tester.pumpAndSettle();
    expect(opened, isFalse);
    expect(
      find.text(
        'The checkout link is invalid. Check payment status or contact the school.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
