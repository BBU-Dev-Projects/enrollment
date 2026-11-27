import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../models/payment.dart';
import '../../models/payway_session.dart';
import '../../services/payment_service.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/gradient_scaffold.dart';

class PayWayCheckoutScreen extends StatefulWidget {
  final PayWaySession? session;
  final int? paymentId;
  final Future<bool> Function(Uri)? openUrl;

  const PayWayCheckoutScreen({
    super.key,
    this.session,
    this.paymentId,
    this.openUrl,
  }) : assert(session != null || paymentId != null);

  @override
  State<PayWayCheckoutScreen> createState() => _PayWayCheckoutScreenState();
}

class _PayWayCheckoutScreenState extends State<PayWayCheckoutScreen>
    with WidgetsBindingObserver {
  final _service = PaymentService();
  PayWaySession? _session;
  String? _error;
  bool _busy = false;
  int get _id => widget.session?.payment.id ?? widget.paymentId!;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _session = widget.session;
    if (_session == null) _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _session?.payment.status == 'pending' &&
        !_busy) {
      _check();
    }
  }

  Future<void> _load() async {
    await _update(() => _service.payWaySession(_id));
  }

  Future<void> _check() async {
    await _update(() => _service.checkPayWay(_id));
  }

  Future<void> _update(Future<PayWaySession> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final session = await action();
      if (mounted) setState(() => _session = session);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = switch (error) {
            ApiException(
              message: 'PayWay is taking too long to respond. Check the payment status before trying again.',
            ) =>
              'Payment is taking longer than expected. Check the status before retrying.',
            ApiException(:final message) => message,
            _ => 'Could not check payment. Please try again.',
          },
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open(String url) async {
    final tr = context.translations.tr;
    final uri = Uri.tryParse(url);
    final safe =
        uri != null &&
        ((uri.scheme == 'https' && uri.host.endsWith('.payway.com.kh')) ||
            (uri.scheme == 'abamobilebank' && uri.host == 'ababank.com'));
    if (!safe) {
      setState(
        () => _error = tr(
          'The checkout link is invalid. Check payment status or contact the school.',
        ),
      );
      return;
    }
    try {
      final opened = widget.openUrl == null
          ? await launchUrl(uri, mode: LaunchMode.externalApplication)
          : await widget.openUrl!(uri);
      if (!opened && mounted) {
        setState(
          () => _error = tr(
            'Could not open this link. Try the checkout in your browser.',
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = tr(
            'Could not open checkout. Try again or use your browser.',
          ),
        );
      }
    }
  }

  Future<void> _cancel() async {
    final tr = context.translations.tr;
    final confirmed = await showConfirmationDialog(
      context,
      title: tr('Cancel this payment?'),
      message: tr(
        'PayWay must confirm the transaction is closed before you can start another payment. Your enrollment is kept.',
      ),
      confirmLabel: tr('Cancel payment'),
      destructive: true,
    );
    if (confirmed == true && mounted) {
      await _update(() => _service.cancelPayWay(_id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    final payment = session?.payment;
    final paid = payment?.status == 'verified';
    final ended = payment?.status == 'rejected';
    return GradientScaffold(
      appBar: AppBar(title: const Text('ABA PayWay')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          if (_busy) const LinearProgressIndicator(),
          if (_error != null) ...[
            ErrorBanner(_error!),
            const SizedBox(height: 16),
          ],
          if (payment == null)
            TextButton(
              onPressed: _busy ? null : _load,
              child: Text(context.tr('Load payment')),
            )
          else ...[
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      paid
                          ? Icons.check_circle_outline
                          : ended
                          ? Icons.cancel_outlined
                          : Icons.account_balance_outlined,
                      size: 36,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      money(payment.amount),
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      paid
                          ? context.tr('Payment confirmed')
                          : ended
                          ? context.tr('Payment closed')
                          : context.tr('Awaiting payment'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      paid
                          ? context.tr(
                              'Your payment has been verified with ABA PayWay. Your enrollment updates when the full fee is paid.',
                            )
                          : ended
                          ? context.tr(
                              'This checkout is closed. Return to your enrollment to choose a payment method again.',
                            )
                          : context.tr(
                              'Complete payment in ABA Mobile or your browser, then check the status here.',
                            ),
                      style: const TextStyle(
                        color: AppColors.muted,
                        height: 1.5,
                      ),
                    ),
                    if (payment.gatewayTransactionId != null) ...[
                      const SizedBox(height: 16),
                      SelectableText(
                        context.tr("Transaction: {0}", [
                          payment.gatewayTransactionId,
                        ]),
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: AppColors.muted),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (!paid && !ended) ...[
              if (session!.abaDeeplink != null) ...[
                FilledButton.icon(
                  onPressed: _busy ? null : () => _open(session.abaDeeplink!),
                  icon: const Icon(Icons.open_in_new),
                  label: Text(context.tr('Open ABA Mobile')),
                ),
                const SizedBox(height: 12),
              ],
              if (session.checkoutUrl != null) ...[
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _open(session.checkoutUrl!),
                  icon: const Icon(Icons.language),
                  label: Text(context.tr('Open PayWay checkout')),
                ),
                const SizedBox(height: 12),
              ],
              FilledButton(
                onPressed: _busy ? null : _check,
                child: Text(context.tr('Check status')),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _busy ? null : _cancel,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                  backgroundColor: Theme.of(context).colorScheme.errorContainer,
                  side: BorderSide(
                    color: Theme.of(
                      context,
                    ).colorScheme.error.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(context.tr('Cancel payment')),
              ),
            ] else
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(context.tr('Back to enrollment')),
              ),
          ],
        ],
      ),
    );
  }
}
