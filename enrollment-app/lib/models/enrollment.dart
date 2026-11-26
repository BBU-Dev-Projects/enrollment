import 'course.dart';
import 'payment.dart';
import 'schedule.dart';
import 'user.dart';

class Enrollment {
  final int id;
  final String status; // pending | approved | rejected | dropped
  final String? enrolledDate;
  final String? remarks;
  final Course? course;
  final Schedule? schedule;
  final User? student; // only sent on the management endpoints
  final List<Payment> payments;
  final PaymentSummary? paymentSummary;

  const Enrollment({
    required this.id,
    required this.status,
    this.enrolledDate,
    this.remarks,
    this.course,
    this.schedule,
    this.student,
    this.payments = const [],
    this.paymentSummary,
  });

  bool get isActive => status == 'pending' || status == 'approved';

  bool get canDrop =>
      status == 'pending' &&
      (paymentSummary?.verified ?? 0) == 0 &&
      (paymentSummary?.pending ?? 0) == 0 &&
      !payments.any((p) => p.status == 'pending' || p.status == 'verified');

  bool get hasPendingPayment => payments.any((p) => p.status == 'pending');
  bool get hasPendingPayWay => payments.any(
    (payment) => payment.method == 'aba_payway' && payment.status == 'pending',
  );
  bool get hasPendingCash => payments.any(
    (payment) => payment.method == 'cash' && payment.status == 'pending',
  );

  /// Same rules as the server: active enrollment, money still owed, and no
  /// payment already waiting for review.
  bool get canPay =>
      isActive &&
      (paymentSummary?.remaining ?? 0) > 0 &&
      (paymentSummary?.pending ?? 0) == 0 &&
      !hasPendingPayment;

  String get nextStepTitle {
    if (status == 'rejected') return 'Enrollment not approved';
    if (status == 'dropped') return 'Enrollment cancelled';
    if (hasPendingPayWay) return 'ABA payment pending';
    if (hasPendingCash) return 'Cash payment pending';
    if (hasPendingPayment || (paymentSummary?.pending ?? 0) > 0) {
      return 'Payment under review';
    }
    if (canPay) return 'Payment needed';
    if (status == 'approved') return 'Enrollment confirmed';
    return 'Enrollment under review';
  }

  String get nextStepMessage {
    if (status == 'rejected') {
      return remarks?.trim().isNotEmpty == true
          ? 'Check the school note before trying again.'
          : 'Choose another schedule or contact the school.';
    }
    if (status == 'dropped') {
      return payments.isEmpty
          ? 'You can choose another course or schedule.'
          : 'Contact the school about any existing payments.';
    }
    if (hasPendingPayWay) {
      return 'Open Payment history to continue checkout, check the result, or cancel this payment.';
    }
    if (hasPendingCash) {
      return 'Pay at the school office. The school will confirm receipt.';
    }
    if (hasPendingPayment || (paymentSummary?.pending ?? 0) > 0) {
      return 'The school will check your payment. No action is needed.';
    }
    if (canPay) {
      return (paymentSummary?.verified ?? 0) > 0
          ? 'You can pay the remaining balance.'
          : 'Pay cash at the school office or pay online with ABA PayWay.';
    }
    if (status == 'approved') return 'Your class details are shown above.';
    return 'The school will review your enrollment.';
  }

  String get statusLabel =>
      status.isEmpty ? '' : status[0].toUpperCase() + status.substring(1);

  factory Enrollment.fromJson(Map<String, dynamic> json) => Enrollment(
    id: json['id'] as int,
    status: (json['status'] ?? '') as String,
    enrolledDate: json['enrolled_date'] as String?,
    remarks: json['remarks'] as String?,
    course: json['course'] is Map<String, dynamic>
        ? Course.fromJson(json['course'] as Map<String, dynamic>)
        : null,
    schedule: json['schedule'] is Map<String, dynamic>
        ? Schedule.fromJson(json['schedule'] as Map<String, dynamic>)
        : null,
    student: json['student'] is Map<String, dynamic>
        ? User.fromJson(json['student'] as Map<String, dynamic>)
        : null,
    payments: json['payments'] is List
        ? (json['payments'] as List)
              .map((e) => Payment.fromJson(e as Map<String, dynamic>))
              .toList()
        : const [],
    paymentSummary: json['payment_summary'] is Map<String, dynamic>
        ? PaymentSummary.fromJson(
            json['payment_summary'] as Map<String, dynamic>,
          )
        : null,
  );
}
