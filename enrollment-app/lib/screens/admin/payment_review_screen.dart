import '../../widgets/responsive_row.dart';
import 'package:flutter/material.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../core/payment_style.dart';
import '../../models/payment.dart';
import '../../services/payment_review_service.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/note_dialog.dart';
import '../../widgets/receipt_image.dart';
import '../../widgets/receipt_viewer.dart';

class PaymentReviewScreen extends StatefulWidget {
  final Payment payment;

  const PaymentReviewScreen({super.key, required this.payment});

  @override
  State<PaymentReviewScreen> createState() => _PaymentReviewScreenState();
}

class _PaymentReviewScreenState extends State<PaymentReviewScreen> {
  final _service = PaymentReviewService();

  bool _busy = false;
  String? _error;

  Payment get _p => widget.payment;

  Future<void> _verify() async {
    final tr = context.translations.tr;
    final ok = await showConfirmationDialog(
      context,
      title: tr('Verify payment?'),
      message: tr("{0} from {1}.\nFull verified payment approves enrollment.", [
        money(_p.amount),
        _p.studentName ?? tr('Student'),
      ]),
      confirmLabel: tr('Verify'),
    );

    if (ok != true || !mounted) return;
    await _run(() => _service.verify(_p.id), tr('Payment verified.'));
  }

  Future<void> _reject() async {
    final tr = context.translations.tr;
    final reason = await showNoteDialog(
      context,
      title: tr('Reject payment?'),
      label: tr('Reason for student'),
      confirmLabel: tr('Reject'),
      required: true,
      destructive: true,
    );

    if (reason == null || !mounted) return;
    await _run(() => _service.reject(_p.id, reason), tr('Payment rejected.'));
  }

  Future<void> _run(Future<void> Function() action, String doneMessage) async {
    final tr = context.translations.tr;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await action();
      if (!mounted) return;
      navigator.pop(true);
      messenger.showSnackBar(AppToast(doneMessage));
    } on ApiException catch (e) {
      // e.g. 409: another reviewer already reviewed it
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = tr('Something went wrong. Please try again.');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = paymentStatusStyle(_p.status, method: _p.method);
    final method = paymentMethodStyle(_p.method);
    final pending = _p.status == 'pending';

    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('Review payment'))),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_error != null) ...[
                    ErrorBanner(_error!),
                    const SizedBox(height: 16),
                  ],
                  if (_p.receiptUrl != null ||
                      (_p.method != 'cash' && _p.method != 'aba_payway')) ...[
                    _receipt(context),
                    const SizedBox(height: 16),
                  ],
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          ResponsiveRow(
                            leading: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                money(_p.amount),
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: status.color.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    status.icon,
                                    size: 16,
                                    color: status.color,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      context.tr(status.label),
                                      style: TextStyle(
                                        color: status.color,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Divider(height: 28),
                          _row(context.tr('Student'), _p.studentName ?? '-'),
                          if (_p.studentEmail != null)
                            _row(context.tr('Email'), _p.studentEmail!),
                          _row(context.tr('Course'), _p.courseTitle ?? '-'),
                          _row(context.tr('Method'), context.tr(method.label)),
                          _row(context.tr('Date'), context.tr(_p.dateText)),
                          if (_p.verifierName != null)
                            _row(context.tr('Reviewed by'), _p.verifierName!),
                        ],
                      ),
                    ),
                  ),
                  if (_p.method == 'aba_payway') ...[
                    const SizedBox(height: 20),
                    Text(
                      context.tr(
                        'ABA PayWay confirms this payment automatically. The school reviews cash and bank transfers.',
                      ),
                      style: TextStyle(color: AppColors.muted),
                    ),
                    if (_p.gatewayTransactionId != null)
                      _row(context.tr('Transaction'), _p.gatewayTransactionId!),
                  ],
                  if (pending && _p.method != 'aba_payway') ...[
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: _busy ? null : _verify,
                      icon: _busy
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_circle_outline),
                      label: Text(context.tr('Verify payment')),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _reject,
                      icon: const Icon(Icons.cancel_outlined),
                      label: Text(context.tr('Reject')),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: theme.colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _receipt(BuildContext context) {
    final url = _p.receiptUrl;

    if (url == null) {
      return Container(
        height: 120,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(context.tr('No receipt image attached')),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () => showReceiptViewer(context, _p.id),
        child: Container(
          height: 300,
          color: Colors.white,
          child: ReceiptImage(paymentId: _p.id),
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(label, style: const TextStyle(color: AppColors.muted)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
