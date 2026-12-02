import 'dart:async';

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
  Timer? _poll;
  int _ticks = 0;
  bool _celebrated = false;
  int get _id => widget.session?.payment.id ?? widget.paymentId!;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _session = widget.session;
    if (_session == null) _load();
    // While the QR is on screen, notice the payment as soon as ABA confirms it.
    // The countdown ticks every second; the status is checked every 5 seconds.
    _poll = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final waiting = _session?.payment.status == 'pending';
      if (waiting && _session?.expiresAt != null) setState(() {});
      if (++_ticks % 5 == 0) _quietCheck();
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _quietCheck() async {
    final session = _session;
    if (_busy || session == null || session.payment.status != 'pending') {
      if (session != null && session.payment.status != 'pending') {
        _poll?.cancel();
      }
      return;
    }
    try {
      final fresh = await _service.checkPayWay(_id);
      if (!mounted || _busy) return;
      _setSession(
        PayWaySession(
          payment: fresh.payment,
          checkoutUrl: fresh.checkoutUrl ?? session.checkoutUrl,
          abaDeeplink: fresh.abaDeeplink ?? session.abaDeeplink,
          qrString: fresh.qrString ?? session.qrString,
          qrImage: fresh.qrImage ?? session.qrImage,
          expiresAt: fresh.expiresAt ?? session.expiresAt,
        ),
      );
    } catch (_) {
      // Quiet background check; the manual button reports errors.
    }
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
      if (mounted) _setSession(session);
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

  /// Stores the latest state and celebrates once when the payment goes through.
  void _setSession(PayWaySession session) {
    final justPaid =
        session.payment.status == 'verified' &&
        _session?.payment.status != 'verified' &&
        !_celebrated;
    setState(() => _session = session);
    if (justPaid) {
      _celebrated = true;
      _poll?.cancel();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showSuccess(session.payment);
      });
    }
  }

  Future<void> _showSuccess(Payment payment) async {
    final done = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierLabel: context.tr('Payment successful'),
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (context, _, _) => _PaymentSuccessDialog(payment: payment),
      transitionBuilder: (context, animation, _, child) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(begin: 0.92, end: 1.0).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          ),
          child: child,
        ),
      ),
    );
    if (done == true && mounted) Navigator.of(context).pop(true);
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

  String? _countdown(DateTime? expires) {
    if (expires == null) return null;
    final left = expires.difference(DateTime.now());
    if (left.isNegative) return '00:00';
    final m = left.inMinutes.toString().padLeft(2, '0');
    final sec = (left.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$sec';
  }

  /// KHQR-style card: red header, merchant, amount, dashed cut, QR, countdown.
  Widget _qrCard(BuildContext context, PayWaySession session) {
    const khqrRed = Color(0xFFE1232E);
    final countdown = _countdown(session.expiresAt);
    final expired = countdown == '00:00';
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Material(
          key: const ValueKey('payway-qr'),
          color: Colors.white,
          elevation: 6,
          shadowColor: Colors.black26,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: khqrRed,
                padding: const EdgeInsets.symmetric(vertical: 14),
                alignment: Alignment.center,
                child: const Text(
                  'KHQR',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('Computer Center'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          session.payment.amount.toStringAsFixed(2),
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Padding(
                          padding: EdgeInsets.only(bottom: 3),
                          child: Text(
                            'USD',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: _DashedLine(),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Opacity(
                    opacity: expired ? 0.15 : 1,
                    child: Image.memory(
                      session.qrImageBytes!,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.none,
                      gaplessPlayback: true,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                child: Column(
                  children: [
                    Text(
                      expired
                          ? context.tr(
                              'This QR has expired. Cancel and start a new payment.',
                            )
                          : context.tr(
                              'Scan with ABA Mobile or any KHQR bank app',
                            ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: expired ? khqrRed : AppColors.muted,
                      ),
                    ),
                    if (countdown != null && !expired) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.5,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              context.tr('Expires in {0}', [countdown]),
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
            if (!paid && !ended && session!.qrImageBytes != null) ...[
              Center(
                child: Text(
                  context.tr('Awaiting payment'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _qrCard(context, session),
            ] else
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
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.muted),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 20),
            if (!paid && !ended) ...[
              if (session!.checkoutUrl != null &&
                  session.qrImageBytes == null) ...[
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _open(session.checkoutUrl!),
                  icon: const Icon(Icons.language),
                  label: Text(context.tr('Open PayWay checkout')),
                ),
                const SizedBox(height: 12),
              ],
              // With a QR on screen the status is checked automatically,
              // so only the link-based checkout needs a manual check.
              if (session.qrImageBytes == null) ...[
                FilledButton.icon(
                  key: const ValueKey('check-status'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _busy ? null : _check,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(context.tr('Check status')),
                ),
                const SizedBox(height: 8),
              ],
              // The QR page stays clean; cancelling lives in Payments history.
              if (session.qrImageBytes == null)
                Center(
                  child: TextButton.icon(
                    key: const ValueKey('cancel-payway'),
                    onPressed: _busy ? null : _cancel,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.muted,
                      textStyle: const TextStyle(fontSize: 13.5),
                    ),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: Text(context.tr('Cancel payment')),
                  ),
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

class _DashedLine extends StatelessWidget {
  const _DashedLine();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const dash = 6.0;
      const gap = 5.0;
      final count = (constraints.maxWidth / (dash + gap)).floor();
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var i = 0; i < count; i++)
            const SizedBox(
              width: dash,
              height: 1.2,
              child: ColoredBox(color: AppColors.line),
            ),
        ],
      );
    },
  );
}

/// Simple success popup: a check that draws in, the amount, and the details.
class _PaymentSuccessDialog extends StatefulWidget {
  final Payment payment;

  const _PaymentSuccessDialog({required this.payment});

  @override
  State<_PaymentSuccessDialog> createState() => _PaymentSuccessDialogState();
}

class _PaymentSuccessDialogState extends State<_PaymentSuccessDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final payment = widget.payment;
    final localizations = MaterialLocalizations.of(context);
    final now = DateTime.now();
    final tick = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.3, 1, curve: Curves.easeOut),
    );

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Material(
            key: const ValueKey('payment-success'),
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: AppColors.ink,
                        shape: BoxShape.circle,
                      ),
                      child: AnimatedBuilder(
                        animation: tick,
                        builder: (context, _) => CustomPaint(
                          painter: _CheckPainter(progress: tick.value),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    context.tr('Payment successful'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    money(payment.amount),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  _row(context.tr('Paid with'), 'ABA PayWay'),
                  _row(
                    context.tr('Date'),
                    '${localizations.formatShortDate(now)} · ${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(now))}',
                  ),
                  if (payment.gatewayTransactionId != null)
                    _row(
                      context.tr('Transaction'),
                      payment.gatewayTransactionId!,
                    ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: Text(context.tr('Done')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.muted),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class _CheckPainter extends CustomPainter {
  final double progress;

  const _CheckPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final path = Path()
      ..moveTo(size.width * 0.3, size.height * 0.52)
      ..lineTo(size.width * 0.45, size.height * 0.66)
      ..lineTo(size.width * 0.71, size.height * 0.38);
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * progress),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.progress != progress;
}
