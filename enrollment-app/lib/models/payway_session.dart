import 'dart:convert';
import 'dart:typed_data';

import 'payment.dart';

class PayWaySession {
  final Payment payment;
  final String? checkoutUrl;
  final String? abaDeeplink;

  /// KHQR text and its ready-made PNG, returned by PayWay while checkout is open.
  final String? qrString;
  final String? qrImage;
  final DateTime? expiresAt;

  const PayWaySession({
    required this.payment,
    this.checkoutUrl,
    this.abaDeeplink,
    this.qrString,
    this.qrImage,
    this.expiresAt,
  });

  /// PNG bytes of the QR, or null when absent or malformed.
  Uint8List? get qrImageBytes {
    const prefix = 'data:image/png;base64,';
    final image = qrImage;
    if (image == null || !image.startsWith(prefix)) return null;
    try {
      return base64Decode(image.substring(prefix.length));
    } on FormatException {
      return null;
    }
  }

  factory PayWaySession.fromJson(Map<String, dynamic> json) => PayWaySession(
    payment: Payment.fromJson(json['payment'] as Map<String, dynamic>),
    checkoutUrl: json['checkout_url'] as String?,
    abaDeeplink: json['aba_deeplink'] as String?,
    qrString: json['qr_string'] as String?,
    qrImage: json['qr_image'] as String?,
    expiresAt: DateTime.tryParse(
      (json['expires_at'] ?? '') as String,
    )?.toLocal(),
  );
}
