import 'package:flutter/material.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../core/payment_style.dart';
import '../../models/enrollment.dart';
import '../../models/payment.dart';
import '../../services/payment_service.dart';
import '../../widgets/app_dropdown_field.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/gradient_scaffold.dart';
import 'payway_checkout_screen.dart';

class PayScreen extends StatefulWidget {
  final Enrollment enrollment;

  const PayScreen({super.key, required this.enrollment});

  @override
  State<PayScreen> createState() => _PayScreenState();
}

class _PayScreenState extends State<PayScreen> {
  static const _methods = ['cash', 'aba_payway'];

  final _service = PaymentService();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountCtrl;

  String _method = 'cash';
  bool _loadingOptions = true;
  bool _paywayAvailable = false;

  String? _error;
  bool _saving = false;

  PaymentSummary get _summary => widget.enrollment.paymentSummary!;
  bool get _isCash => _method == 'cash';

  @override
  void initState() {
    super.initState();
    _amountCtrl = TextEditingController(
      text: _summary.remaining.toStringAsFixed(2),
    );
    _loadOptions();
  }

  Future<void> _loadOptions() async {
    setState(() => _loadingOptions = true);
    try {
      final available = await _service.payWayAvailable();
      if (!mounted) return;
      setState(() {
        _paywayAvailable = available;
        _loadingOptions = false;
        if (!available) _method = 'cash';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingOptions = false;
        _paywayAvailable = false;
        _method = 'cash';
      });
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final tr = context.translations.tr;
    if (_saving || !_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      if (!_isCash) {
        final session = await _service.startPayWay(
          enrollmentId: widget.enrollment.id,
          amount: double.parse(_amountCtrl.text.trim()),
        );
        if (!mounted) return;
        await navigator.push(
          MaterialPageRoute(
            builder: (_) => PayWayCheckoutScreen(session: session),
          ),
        );
        if (mounted) navigator.pop(true);
        return;
      }
      final message = await _service.submit(
        enrollmentId: widget.enrollment.id,
        amount: double.parse(_amountCtrl.text.trim()),
        method: _method,
      );

      if (!mounted) return;
      navigator.pop(true);
      messenger.showSnackBar(AppToast(message));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = tr('Something went wrong. Please try again.');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = _summary;

    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('Make a payment'))),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      widget.enrollment.course?.title ?? context.tr('Course'),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            _row(context.tr('Course fee'), money(s.fee)),
                            _row(context.tr('Paid'), money(s.verified)),
                            if (s.pending > 0)
                              _row(
                                context.tr('Waiting for review'),
                                money(s.pending),
                              ),
                            const Divider(height: 20),
                            _row(
                              context.tr('Balance'),
                              money(s.remaining),
                              bold: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_error != null) ...[
                      ErrorBanner(_error!),
                      const SizedBox(height: 16),
                    ],
                    TextFormField(
                      controller: _amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: context.tr('Amount (USD)'),
                        hintText: context.tr('Enter payment amount'),
                        prefixIcon: const Icon(Icons.attach_money),
                        helperText: context.tr(
                          'Partial payments are accepted.',
                        ),
                        helperMaxLines: 2,
                      ),
                      validator: (v) {
                        final n = double.tryParse((v ?? '').trim());
                        if (n == null || n <= 0) {
                          return context.tr('Enter an amount');
                        }
                        if (n > s.remaining + 0.001) {
                          return context.tr("The most you can pay is {0}", [
                            money(s.remaining),
                          ]);
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    AppDropdownField<String>(
                      key: ValueKey('$_method-$_paywayAvailable'),
                      initialValue: _method,
                      decoration: InputDecoration(
                        labelText: context.tr('Payment method'),
                      ),
                      items: [
                        for (final m in _methods)
                          DropdownMenuItem(
                            value: m,
                            enabled: m != 'aba_payway' || _paywayAvailable,
                            child: Row(
                              children: [
                                Icon(
                                  paymentMethodStyle(m).icon,
                                  size: 19,
                                  color: AppColors.muted,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    context.tr(paymentMethodStyle(m).label),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                      onChanged: _saving
                          ? null
                          : (value) {
                              if (value == null ||
                                  (value == 'aba_payway' &&
                                      !_paywayAvailable)) {
                                return;
                              }
                              setState(() {
                                _method = value;
                                _error = null;
                              });
                            },
                    ),
                    const SizedBox(height: 12),
                    if (_loadingOptions) const LinearProgressIndicator(),
                    if (!_loadingOptions && !_paywayAvailable) ...[
                      Text(
                        context.tr('ABA is not available right now.'),
                        style: TextStyle(color: AppColors.muted),
                      ),
                      TextButton(
                        onPressed: _loadOptions,
                        child: Text(context.tr('Check availability')),
                      ),
                    ],
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        _isCash
                            ? context.tr('Pay at the school office.')
                            : context.tr('Confirmed automatically by ABA.'),
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _saving ? null : _submit,
                      child: _saving
                          ? SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.onInk,
                              ),
                            )
                          : Text(
                              _isCash
                                  ? context.tr('Pay at school')
                                  : context.tr('Continue to ABA'),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
      fontSize: bold ? 16 : 14,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: 12),
          Text(value, style: style),
        ],
      ),
    );
  }
}
