import 'package:flutter/material.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../core/payment_style.dart';
import '../../models/enrollment.dart';
import '../../models/payment.dart';
import '../../services/payment_service.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/list_page_view.dart';
import '../../widgets/paginated_list.dart';
import '../../widgets/pagination_controls.dart';
import '../../widgets/receipt_viewer.dart';
import '../../widgets/responsive_row.dart';
import 'payway_checkout_screen.dart';

class PaymentHistoryScreen extends StatefulWidget {
  final Enrollment enrollment;

  const PaymentHistoryScreen({super.key, required this.enrollment});

  @override
  State<PaymentHistoryScreen> createState() => _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends State<PaymentHistoryScreen> {
  final _pagination = PaginationController();

  @override
  void dispose() {
    _pagination.dispose();
    super.dispose();
  }

  /// The server stores a rejection reason in the enrollment remarks as
  /// "[Payment #12 rejected] reason". Pull out the one for [p].
  String? _rejectReason(Payment p) {
    final marker = '[Payment #${p.id} rejected]';
    for (final line in (widget.enrollment.remarks ?? '').split('\n')) {
      if (line.startsWith(marker)) {
        final reason = line.substring(marker.length).trim();
        return reason.isEmpty ? null : reason;
      }
    }
    return null;
  }

  Future<void> _cancelCash(BuildContext context, Payment p) async {
    final tr = context.translations.tr;
    final confirmed = await showConfirmationDialog(
      context,
      title: tr('Cancel cash payment?'),
      message: tr(
        'Only cancel if you have not paid yet. You can choose another method after.',
      ),
      confirmLabel: tr('Cancel payment'),
      cancelLabel: tr('Keep it'),
      destructive: true,
    );
    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      final message = await PaymentService().cancelCash(p.id);
      messenger.showSnackBar(AppToast(tr(message)));
      navigator.pop(
        true,
      ); // the enrollment list reloads and offers payment again
    } on ApiException catch (e) {
      messenger.showSnackBar(AppToast(e.message, isError: true));
    } catch (_) {
      messenger.showSnackBar(
        AppToast(tr('Something went wrong. Please try again.'), isError: true),
      );
    }
  }

  Future<void> _cancelPayWay(BuildContext context, Payment p) async {
    final tr = context.translations.tr;
    final confirmed = await showConfirmationDialog(
      context,
      title: tr('Cancel this payment?'),
      message: tr(
        'PayWay must confirm the transaction is closed before you can start another payment. Your enrollment is kept.',
      ),
      confirmLabel: tr('Cancel payment'),
      cancelLabel: tr('Keep it'),
      destructive: true,
    );
    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await PaymentService().cancelPayWay(p.id);
      messenger.showSnackBar(
        AppToast(
          tr('Checkout cancelled. You can choose a payment method again.'),
        ),
      );
      navigator.pop(
        true,
      ); // the enrollment list reloads and offers payment again
    } on ApiException catch (e) {
      messenger.showSnackBar(AppToast(e.message, isError: true));
    } catch (_) {
      messenger.showSnackBar(
        AppToast(tr('Something went wrong. Please try again.'), isError: true),
      );
    }
  }

  Future<void> _continuePayment(BuildContext context, Payment payment) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PayWayCheckoutScreen(paymentId: payment.id),
      ),
    );
    if (context.mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final payments = widget.enrollment.payments;

    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('Payment history'))),
      body: ListPageView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        header: [
          Text(
            widget.enrollment.course?.title ?? context.tr('Course'),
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
        footer: PaginationFooter(controller: _pagination),
        children: [
          PaginatedList(
            items: payments,
            resetKey: widget.enrollment.id,
            controller: _pagination,
            itemBuilder: (context, p) => _card(context, p),
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, Payment p) {
    final theme = Theme.of(context);
    final status = paymentStatusStyle(p.status, method: p.method);
    final method = paymentMethodStyle(p.method);
    final reason = p.status == 'rejected' ? _rejectReason(p) : null;
    final canChangeMethod = p.method == 'cash' && p.status == 'pending';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ResponsiveRow(
              leading: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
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
            if (canChangeMethod) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr(
                        'Waiting for the school to confirm your cash payment.',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    key: ValueKey('cancel-cash-${p.id}'),
                    onPressed: () => _cancelCash(context, p),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(context.tr('Change method')),
                  ),
                ],
              ),
            ],
            if (p.status == 'cancelled')
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  context.tr('You cancelled this cash payment.'),
                  style: theme.textTheme.bodySmall,
                ),
              ),
            if (p.method == 'aba_payway') ...[
              const SizedBox(height: 10),
              if (p.gatewayTransactionId != null)
                Text(
                  context.tr("Transaction: {0}", [p.gatewayTransactionId]),
                  style: theme.textTheme.bodySmall,
                ),
              // Cancelling lives here so the QR page stays clean.
              if (p.status == 'pending')
                Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    TextButton.icon(
                      key: ValueKey('cancel-payway-${p.id}'),
                      onPressed: () => _cancelPayWay(context, p),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: Text(context.tr('Cancel payment')),
                      style: TextButton.styleFrom(
                        foregroundColor: theme.colorScheme.error,
                      ),
                    ),
                    FilledButton(
                      key: ValueKey('continue-payway-${p.id}'),
                      onPressed: () => _continuePayment(context, p),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        visualDensity: VisualDensity.compact,
                        textStyle: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: Text(context.tr('Continue payment')),
                    ),
                  ],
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
