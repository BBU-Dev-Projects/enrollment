import 'payment.dart';

class PayWaySession {
  final Payment payment;
  final String? checkoutUrl;
  final String? abaDeeplink;

  const PayWaySession({
    required this.payment,
    this.checkoutUrl,
    this.abaDeeplink,
  });

  factory PayWaySession.fromJson(Map<String, dynamic> json) => PayWaySession(
    payment: Payment.fromJson(json['payment'] as Map<String, dynamic>),
    checkoutUrl: json['checkout_url'] as String?,
    abaDeeplink: json['aba_deeplink'] as String?,
  );
}
