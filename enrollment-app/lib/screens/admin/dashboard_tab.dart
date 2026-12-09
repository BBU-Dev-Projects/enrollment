import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../core/greeting.dart';
import '../../core/payment_style.dart';
import '../../models/dashboard_stats.dart';
import '../../models/payment.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/language_switch.dart';
import '../../widgets/responsive_row.dart';
import '../../widgets/theme_mode_switch.dart';
import '../../widgets/user_avatar.dart';
import 'manage_courses_screen.dart';
import 'manage_payments_screen.dart';
import 'manage_users_screen.dart';
import 'payment_review_screen.dart';

class DashboardTab extends StatelessWidget {
  /// Called when a card is tapped, to jump to the filtered list.
  /// `null` means "all statuses".
  final void Function(String? status) onOpenStatus;
  final VoidCallback onOpenProfile;

  const DashboardTab({
    super.key,
    required this.onOpenStatus,
    required this.onOpenProfile,
  });

  /// Opens the Payments screen, then refreshes the numbers when you come back.
  Future<void> _openPayments(BuildContext context, [String? status]) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ManagePaymentsScreen(initialStatus: status),
      ),
    );
    if (context.mounted) context.read<DashboardProvider>().load();
  }

  Future<void> _openOverview(BuildContext context, Widget screen) async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => screen));
    if (context.mounted) context.read<DashboardProvider>().load();
  }

  Future<void> _review(BuildContext context, Payment p) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => PaymentReviewScreen(payment: p)),
    );
    if (changed == true && context.mounted) {
      context.read<DashboardProvider>().load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final dash = context.watch<DashboardProvider>();
    final user = context.watch<AuthProvider>().user;
    if (user == null) return const SizedBox.shrink();

    final stats = dash.stats;
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: () => context.read<DashboardProvider>().load(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          // ---- Greeting ----
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(timeGreeting(DateTime.now())),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                    Text(
                      user.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const LanguageSwitch(),
              const SizedBox(width: 4),
              const ThemeModeSwitch(),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: onOpenProfile,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                  ),
                  child: UserAvatar(
                    name: user.name,
                    url: user.profileImageUrl,
                    role: user.role,
                    gender: user.gender,
                    radius: 22,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          if (dash.error != null) ...[
            ErrorBanner(dash.error!),
            TextButton.icon(
              onPressed: () => context.read<DashboardProvider>().load(),
              icon: const Icon(Icons.refresh),
              label: Text(context.tr('Try again')),
            ),
          ] else if (stats == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            _pendingPanel(context, stats.count('pending')),
            const SizedBox(height: 28),
            Text(context.tr('Overview'), style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            _OverviewPanel(
              metrics: [
                _OverviewMetric(
                  label: context.tr('All requests'),
                  value: stats.enrollments.values.fold(0, (a, b) => a + b),
                  icon: Icons.assignment_outlined,
                  onTap: () => onOpenStatus(null),
                ),
                _OverviewMetric(
                  label: context.tr('Approved'),
                  value: stats.count('approved'),
                  icon: Icons.check_circle_outline,
                  onTap: () => onOpenStatus('approved'),
                ),
                _OverviewMetric(
                  label: context.tr('Rejected'),
                  value: stats.count('rejected'),
                  icon: Icons.cancel_outlined,
                  onTap: () => onOpenStatus('rejected'),
                ),
                _OverviewMetric(
                  label: context.tr('Dropped'),
                  value: stats.count('dropped'),
                  icon: Icons.remove_circle_outline,
                  onTap: () => onOpenStatus('dropped'),
                ),
                _OverviewMetric(
                  label: context.tr('Students'),
                  value: stats.totalStudents,
                  onTap: () => _openOverview(
                    context,
                    const ManageUsersScreen(initialRole: 'student'),
                  ),
                  icon: Icons.groups_outlined,
                ),
                _OverviewMetric(
                  label: context.tr('Active courses'),
                  value: stats.activeCourses,
                  onTap: () => _openOverview(
                    context,
                    const ManageCoursesScreen(initialStatus: 'active'),
                  ),
                  icon: Icons.menu_book_outlined,
                ),
              ],
            ),
            ..._paymentsSection(context, stats),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Payments
  // ---------------------------------------------------------------------------

  List<Widget> _paymentsSection(BuildContext context, DashboardStats stats) {
    final theme = Theme.of(context);

    return [
      const SizedBox(height: 28),
      ResponsiveRow(
        leading: Text(
          context.tr('Payments'),
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        trailing: TextButton(
          onPressed: () => _openPayments(context),
          child: Text(context.tr('See all')),
        ),
      ),
      Text(
        context.tr('Revenue counts verified payments only.'),
        style: theme.textTheme.bodySmall?.copyWith(color: AppColors.muted),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: _MoneyCard(
              label: context.tr('This month'),
              value: money(stats.revenueThisMonth),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _MoneyCard(
              label: context.tr('All time'),
              value: money(stats.revenueTotal),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      _paymentCounts(context, stats),
      if (stats.recentPendingPayments.isNotEmpty) ...[
        const SizedBox(height: 24),
        Text(
          context.tr('Needs review'),
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        for (final p in stats.recentPendingPayments)
          _PendingPaymentTile(payment: p, onTap: () => _review(context, p)),
      ],
    ];
  }

  Widget _paymentCounts(BuildContext context, DashboardStats stats) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          for (final s in const ['pending', 'verified', 'rejected'])
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => _openPayments(context, s),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Column(
                    children: [
                      Text(
                        '${stats.paymentCount(s)}',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: paymentStatusStyle(s).color,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.tr(paymentStatusStyle(s).label),
                        textAlign: TextAlign.center,
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Pending enrollments
  // ---------------------------------------------------------------------------

  Widget _pendingPanel(BuildContext context, int pending) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: AppColors.ink,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Stack(
      children: [
        Positioned(
          right: -12,
          top: -14,
          child: IgnorePointer(
            child: Icon(
              Icons.pending_actions_outlined,
              size: 112,
              color: AppColors.onInk.withValues(alpha: 0.07),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('Pending enrollments'),
                style: TextStyle(
                  color: AppColors.onInk.withValues(alpha: 0.7),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.1,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '$pending',
                style: TextStyle(
                  color: AppColors.onInk,
                  fontSize: 38,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1.2,
                  height: 1,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 18),
              if (pending > 0)
                FilledButton(
                  onPressed: () => onOpenStatus('pending'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.onInk,
                    foregroundColor: AppColors.ink,
                    minimumSize: const Size.fromHeight(42),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(context.tr('Review requests')),
                  ),
                )
              else
                Text(
                  context.tr('No requests waiting for review.'),
                  style: TextStyle(
                    color: AppColors.onInk.withValues(alpha: 0.6),
                    fontSize: 13,
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _OverviewMetric {
  final String label;
  final int value;
  final IconData icon;
  final VoidCallback? onTap;

  const _OverviewMetric({
    required this.label,
    required this.value,
    required this.icon,
    this.onTap,
  });
}

class _OverviewPanel extends StatelessWidget {
  final List<_OverviewMetric> metrics;

  const _OverviewPanel({required this.metrics});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < metrics.length; i += 2)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _metric(
                      metrics[i],
                      showRight: i + 1 < metrics.length,
                      showBottom: i + 2 < metrics.length,
                    ),
                  ),
                  if (i + 1 < metrics.length)
                    Expanded(
                      child: _metric(
                        metrics[i + 1],
                        showRight: false,
                        showBottom: i + 2 < metrics.length,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _metric(
    _OverviewMetric metric, {
    required bool showRight,
    required bool showBottom,
  }) {
    return InkWell(
      onTap: metric.onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        decoration: BoxDecoration(
          border: Border(
            right: showRight
                ? BorderSide(color: AppColors.line)
                : BorderSide.none,
            bottom: showBottom
                ? BorderSide(color: AppColors.line)
                : BorderSide.none,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(metric.icon, size: 16, color: AppColors.muted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    metric.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${metric.value}',
              style: TextStyle(
                color: AppColors.ink,
                fontSize: 26,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.7,
                height: 1,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A money amount (text), e.g. "This month  $450.00".
class _MoneyCard extends StatelessWidget {
  final String label;
  final String value;

  const _MoneyCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.muted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.6,
                color: AppColors.ink,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One payment waiting for review. Tap to open the review screen.
class _PendingPaymentTile extends StatelessWidget {
  final Payment payment;
  final VoidCallback onTap;

  const _PendingPaymentTile({required this.payment, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final method = paymentMethodStyle(payment.method);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: ResponsiveRow(
            leading: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: method.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(method.icon, color: method.color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        payment.studentName ?? context.tr('Student'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${payment.courseTitle ?? context.tr('Course')} · ${context.tr(method.label)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      money(payment.amount),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                Icon(Icons.chevron_right, color: AppColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
