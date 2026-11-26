import '../../widgets/responsive_row.dart';
import '../../widgets/paginated_list.dart';
import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../core/payment_style.dart';
import '../../models/enrollment.dart';
import '../../models/payment.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/list_page_view.dart';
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
      appBar: AppBar(title: Text(context.tr('Payments'))),
      body: ListPageView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        header: [
          Text(
            enrollment.course?.title ?? context.tr('Course'),
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
        ],
        emptyState: payments.isEmpty
            ? EmptyState(
                message: context.tr('No payments yet'),
                description: context.tr(
                  'Payments for this enrollment will appear here.',
                ),
              )
            : null,
        children: [
          PaginatedList(
            items: payments,
            resetKey: enrollment.id,
            itemBuilder: (context, p) => _card(context, p),
          ),
        ],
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
            ResponsiveRow(
              leading: Row(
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
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            money(p.amount),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          '${context.tr(method.label)} · ${context.tr(p.dateText)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              trailing: Container(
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
                    Flexible(
                      child: Text(
                        context.tr(status.label),
                        style: TextStyle(
                          color: status.color,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (p.status == 'verified' && p.verifierName != null) ...[
              const SizedBox(height: 8),
              Text(
                context.tr("Confirmed by {0}", [p.verifierName]),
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
                child: Text(context.tr("Reason: {0}", [reason])),
              ),
            ],
            if (p.receiptUrl != null) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => showReceiptViewer(context, p.id),
                  icon: const Icon(Icons.receipt_long_outlined),
                  label: Text(context.tr('View receipt')),
                ),
              ),
            ],
            if (p.method == 'aba_payway') ...[
              const SizedBox(height: 10),
              if (p.gatewayTransactionId != null)
                Text(
                  context.tr("Transaction: {0}", [p.gatewayTransactionId]),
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
                  label: Text(context.tr('Continue or check payment')),
                ),
              if (p.status == 'rejected')
                Text(
                  p.gatewayStatus == 'CANCELLED'
                      ? context.tr(
                          'Checkout cancelled. You can choose a payment method again.',
                        )
                      : context.tr(
                          'Checkout was not completed. You can try again.',
                        ),
                  style: theme.textTheme.bodySmall,
                ),
            ],
          ],
        ),
      ),
    );
  }
}
