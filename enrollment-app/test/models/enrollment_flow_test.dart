import 'package:enrollment_sys_app/models/enrollment.dart';
import 'package:enrollment_sys_app/models/payment.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const unpaid = PaymentSummary(
    fee: 100,
    verified: 0,
    pending: 0,
    remaining: 100,
    isFullyPaid: false,
  );
  const waiting = PaymentSummary(
    fee: 100,
    verified: 0,
    pending: 20,
    remaining: 80,
    isFullyPaid: false,
  );
  const partial = PaymentSummary(
    fee: 100,
    verified: 20,
    pending: 0,
    remaining: 80,
    isFullyPaid: false,
  );
  const paid = PaymentSummary(
    fee: 100,
    verified: 100,
    pending: 0,
    remaining: 0,
    isFullyPaid: true,
  );

  for (final status in ['pending', 'approved', 'rejected', 'dropped']) {
    for (final paymentStatus in [
      null,
      'pending',
      'verified',
      'rejected',
      'cancelled',
    ]) {
      test(
        '$status enrollment has correct actions with $paymentStatus payment',
        () {
          final enrollment = Enrollment(
            id: 1,
            status: status,
            paymentSummary: unpaid,
            payments: [
              if (paymentStatus != null)
                Payment(
                  id: 1,
                  enrollmentId: 1,
                  amount: 20,
                  method: 'cash',
                  status: paymentStatus,
                ),
            ],
          );
          expect(
            enrollment.isActive,
            status == 'pending' || status == 'approved',
          );
          expect(
            enrollment.canDrop,
            status == 'pending' &&
                paymentStatus != 'pending' &&
                paymentStatus != 'verified',
          );
          expect(
            enrollment.canPay,
            (status == 'pending' || status == 'approved') &&
                paymentStatus != 'pending',
          );
        },
      );
    }
  }

  test(
    'payment summaries prevent cancellation even when records are omitted',
    () {
      for (final summary in [waiting, partial, paid]) {
        final enrollment = Enrollment(
          id: 1,
          status: 'pending',
          paymentSummary: summary,
        );
        expect(enrollment.canDrop, isFalse);
      }
    },
  );

  test(
    'an unpaid enrollment prompts payment while partial payments show the balance step',
    () {
      const fresh = Enrollment(
        id: 1,
        status: 'pending',
        paymentSummary: unpaid,
      );
      expect(fresh.canPay, isTrue);
      expect(fresh.nextStepTitle, 'Payment needed');
      expect(
        fresh.nextStepMessage,
        'Pay cash at the school office or pay online with ABA PayWay.',
      );
      const installment = Enrollment(
        id: 1,
        status: 'approved',
        paymentSummary: partial,
      );
      expect(installment.canPay, isTrue);
      expect(installment.nextStepMessage, 'You can pay the remaining balance.');
    },
  );

  test(
    'pending payment summaries prevent duplicate payments even without payment records',
    () {
      const enrollment = Enrollment(
        id: 1,
        status: 'pending',
        paymentSummary: waiting,
      );
      expect(enrollment.canPay, isFalse);
      expect(enrollment.nextStepTitle, 'Payment under review');
    },
  );

  test('approval, cancellation and rejection have distinct next steps', () {
    const approved = Enrollment(
      id: 1,
      status: 'approved',
      paymentSummary: paid,
    );
    expect(approved.nextStepTitle, 'Enrollment confirmed');
    expect(approved.canPay, isFalse);
    const rejected = Enrollment(
      id: 1,
      status: 'rejected',
      paymentSummary: unpaid,
    );
    expect(rejected.nextStepTitle, 'Enrollment not approved');
    expect(rejected.canPay, isFalse);
    const dropped = Enrollment(
      id: 1,
      status: 'dropped',
      paymentSummary: unpaid,
    );
    expect(
      dropped.nextStepMessage,
      'You can choose another course or schedule.',
    );
    expect(dropped.canPay, isFalse);
    const droppedWithPayment = Enrollment(
      id: 1,
      status: 'dropped',
      payments: [
        Payment(
          id: 1,
          enrollmentId: 1,
          amount: 20,
          method: 'cash',
          status: 'verified',
        ),
      ],
    );
    expect(
      droppedWithPayment.nextStepMessage,
      'Contact the school about any existing payments.',
    );
  });

  test('free enrollments wait for review without prompting payment', () {
    const enrollment = Enrollment(
      id: 1,
      status: 'pending',
      paymentSummary: PaymentSummary(
        fee: 0,
        verified: 0,
        pending: 0,
        remaining: 0,
        isFullyPaid: false,
      ),
    );
    expect(enrollment.canPay, isFalse);
    expect(enrollment.nextStepTitle, 'Enrollment under review');
  });

  test(
    'choosing cash tells the student to pay at school before confirmation',
    () {
      const enrollment = Enrollment(
        id: 1,
        status: 'pending',
        paymentSummary: waiting,
        payments: [
          Payment(
            id: 1,
            enrollmentId: 1,
            amount: 20,
            method: 'cash',
            status: 'pending',
          ),
        ],
      );
      expect(enrollment.canPay, isFalse);
      expect(enrollment.nextStepTitle, 'Cash payment pending');
      expect(
        enrollment.nextStepMessage,
        'Pay at the school office. The school will confirm receipt.',
      );
    },
  );
}
