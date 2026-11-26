import 'package:image_picker/image_picker.dart';

import '../core/api_client.dart';
import '../models/payway_session.dart';

class PaymentService {
  final ApiClient _api = ApiClient.instance;

  Future<bool> payWayAvailable() async {
    final response = await _api.get('/payments/options');
    return (response['data'] as Map<String, dynamic>)['aba_payway'] == true;
  }

  Future<PayWaySession> startPayWay({
    required int enrollmentId,
    required double amount,
  }) async {
    final response = await _api.post(
      '/payments/payway',
      body: {
        'enrollment_id': enrollmentId,
        'amount': amount.toStringAsFixed(2),
      },
    );
    return PayWaySession.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<PayWaySession> payWaySession(int id) async {
    final response = await _api.get('/payments/$id/payway/session');
    return PayWaySession.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<PayWaySession> checkPayWay(int id) async {
    final response = await _api.post('/payments/$id/payway/check');
    return PayWaySession.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<PayWaySession> cancelPayWay(int id) async {
    final response = await _api.post('/payments/$id/payway/cancel');
    return PayWaySession.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Withdraws a pending cash payment so another method can be chosen.
  Future<String> cancelCash(int id) async {
    final res = await _api.post('/payments/$id/cancel');
    return (res['message'] ?? 'Cash payment cancelled.') as String;
  }

  /// POST /payments (multipart). Returns the server's message.
  /// Throws ApiException, e.g. "Amount exceeds the remaining balance of $20.00."
  Future<String> submit({
    required int enrollmentId,
    required double amount,
    required String method,
    XFile? receipt,
  }) async {
    final bytes = receipt == null ? null : await receipt.readAsBytes();

    final res = await _api.postMultipart(
      '/payments',
      fields: {
        'enrollment_id': '$enrollmentId',
        'amount': amount.toStringAsFixed(2),
        'payment_method': method,
      },
      fileField: receipt == null ? null : 'receipt_image',
      fileBytes: bytes,
      fileName: receipt?.name,
    );

    return (res['message'] ?? 'Payment submitted.') as String;
  }
}
