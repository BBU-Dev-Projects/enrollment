import 'package:flutter/material.dart';

import '../../widgets/empty_state.dart';
import '../../widgets/list_page_view.dart';

import '../../core/app_colors.dart';
import '../../core/payment_style.dart';
import '../../models/enrollment.dart';
import '../../models/payment.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/receipt_viewer.dart';
import 'payway_checkout_screen.dart';

class PaymentHistoryScreen extends StatelessWidget {
  final Enrollment enrollment;

  const PaymentHistoryScreen({super.key, required this.enrollment});

  /// The server stores a rejection reason in the enrollment remarks as
  /// "[Payment #12 rejected] reason". Pull out the one for [p].
  String? _rejectReason(Payment p) {
    final marker = '[Payment #${p.id} rejected]';
    for (final line in (enrollment.remarks ?? '').split('\n')) {
      if (line.startsWith(marker)) {
        final reason = line.substring(marker.length).trim();
        return reason.isEmpty ? null : reason;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final payments = enrollment.payments;

    return GradientScaffold(
      appBar: AppBar(title: const Text('Payments')),
      body: ListPageView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        header: [
          Text(
            enrollment.course?.title ?? 'Course',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
        ],
        emptyState: payments.isEmpty
            ? const EmptyState(
                message: 'No payments yet',
                description: 'Payments for this enrollment will appear here.',
              )
            : null,
        children: [for (final p in payments) _card(context, p)],
      ),
    );
  }

  Widget _card(BuildContext context, Payment p) {
    final theme = Theme.of(context);
    final status = paymentStatusStyle(p.status);
    final method = paymentMethodStyle(p.method);
    final reason = p.status == 'rejected' ? _rejectReason(p) : null;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: method.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(method.icon, color: method.color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        money(p.amount),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${method.label} · ${p.dateText}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: status.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(status.icon, size: 14, color: status.color),
                      const SizedBox(width: 4),
                      Text(
                        status.label,
                        style: TextStyle(
                          color: status.color,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (p.status == 'verified' && p.verifierName != null) ...[
              const SizedBox(height: 8),
              Text(
                'Confirmed by ${p.verifierName}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                ),
              ),
            ],
            if (reason != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text('Reason: $reason'),
              ),
            ],
            if (p.receiptUrl != null) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => showReceiptViewer(context, p.id),
                  icon: const Icon(Icons.receipt_long_outlined),
                  label: const Text('View receipt'),
                ),
              ),
            ],
            if (p.method == 'aba_payway') ...[
              const SizedBox(height: 10),
              if (p.gatewayTransactionId != null)
                Text(
                  'Transaction: ${p.gatewayTransactionId}',
                  style: theme.textTheme.bodySmall,
                ),
              if (p.status == 'pending')
                TextButton.icon(
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PayWayCheckoutScreen(paymentId: p.id),
                      ),
                    );
                    if (context.mounted) Navigator.of(context).pop(true);
                  },
                  icon: const Icon(Icons.account_balance_outlined),
                  label: const Text('Continue or check payment'),
                ),
              if (p.status == 'rejected')
                Text(
                  p.gatewayStatus == 'CANCELLED'
                      ? 'Checkout cancelled. You can choose a payment method again.'
                      : 'Checkout was not completed. You can try again.',
                  style: theme.textTheme.bodySmall,
                ),
            ],
          ],
        ),
      ),
    );
  }
}
