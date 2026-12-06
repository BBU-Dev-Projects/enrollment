import '../../widgets/responsive_row.dart';
import '../../widgets/pagination_controls.dart';
import 'package:flutter/material.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../core/payment_style.dart';
import '../../models/payment.dart';
import '../../services/payment_review_service.dart';
import '../../widgets/category_chip.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/enrollment_illustration.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/scrollable_chip_row.dart';
import 'payment_review_screen.dart';

class ManagePaymentsScreen extends StatefulWidget {
  /// Which filter to open on; null shows all payments.
  final String? initialStatus;

  const ManagePaymentsScreen({super.key, this.initialStatus});

  @override
  State<ManagePaymentsScreen> createState() => _ManagePaymentsScreenState();
}

class _ManagePaymentsScreenState extends State<ManagePaymentsScreen> {
  final _service = PaymentReviewService();

  List<Payment> _items = [];
  String? _status; // null = all
  int _page = 1;
  int _requestedPage = 1;
  int _lastPage = 1;
  int _total = 0;

  bool _loading = true;
  String? _error;

  int _requestId = 0; // ignores answers from out-of-date requests

  @override
  void initState() {
    super.initState();
    _status = widget.initialStatus;
    _load();
  }

  Future<void> _load({int page = 1}) async {
    final id = ++_requestId;
    final target = page;

    setState(() {
      _loading = true;
      _requestedPage = target;
      _error = null;
    });

    try {
      final res = await _service.fetch(status: _status, page: target);
      if (!mounted || id != _requestId) return;

      if (target > res.lastPage) {
        await _load(page: res.lastPage);
        return;
      }
      setState(() {
        _items = res.items;
        _page = target;
        _lastPage = res.lastPage;
        _total = res.total;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _error = context.tr('Could not load payments.');
        _loading = false;
      });
    }
  }

  void _setStatus(String? status) {
    if (_status == status) return;
    _status = status;
    _items = [];
    _page = 1;
    _load();
  }

  Future<void> _open(Payment p) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => PaymentReviewScreen(payment: p)),
    );
    if (changed == true && mounted) _load(page: _page);
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('Payments'))),
      body: Column(
        children: [
          ScrollableChipRow(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
            children: [
              CategoryChip(
                label: context.tr('All'),
                icon: Icons.apps_rounded,
                color: AppColors.primary,
                selected: _status == null,
                onTap: () => _setStatus(null),
              ),
              for (final s in const [
                'pending',
                'verified',
                'rejected',
                'cancelled',
              ])
                CategoryChip(
                  label: context.tr(paymentStatusStyle(s).label),
                  icon: paymentStatusStyle(s).icon,
                  color: paymentStatusStyle(s).color,
                  selected: _status == s,
                  onTap: () => _setStatus(s),
                ),
            ],
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  if (!_loading && _error == null && _items.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                        child: EmptyState(
                          illustration: const EnrollmentIllustration(),
                          message: _status == null
                              ? context.tr('No payments yet')
                              : context.tr("No {0} payments", [
                                  context
                                      .tr(paymentStatusStyle(_status!).label)
                                      .toLowerCase(),
                                ]),
                          description: _status == null
                              ? context.tr('Student payments will appear here.')
                              : context.tr('Try another payment status.'),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                      sliver: SliverList.list(children: _listChildren(context)),
                    ),
                  if (_items.isNotEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                          child: PaginationControls(
                            page: _page,
                            lastPage: _lastPage,
                            isLoading: _loading,
                            onPageChanged: (page) => _load(page: page),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _listChildren(BuildContext context) {
    if (_loading && _items.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }

    return [
      if (_error != null) ...[
        ErrorBanner(_error!),
        TextButton.icon(
          onPressed: () => _load(page: _requestedPage),
          icon: const Icon(Icons.refresh),
          label: Text(context.tr('Try again')),
        ),
      ],
      if (_loading) const LinearProgressIndicator(),

      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          '$_total ${_total == 1 ? context.tr('payment') : context.tr('payments')}',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppColors.muted),
        ),
      ),
      for (final p in _items) _card(context, p),
    ];
  }

  Widget _card(BuildContext context, Payment p) {
    final theme = Theme.of(context);
    final status = paymentStatusStyle(p.status, method: p.method);
    final method = paymentMethodStyle(p.method);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(p),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: ResponsiveRow(
            leading: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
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
                        p.studentName ?? context.tr('Student'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        p.courseTitle ?? context.tr('Course'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 4),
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
            trailing: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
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
                if (_status == null) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: status.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
