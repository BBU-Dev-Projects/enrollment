import '../../widgets/responsive_row.dart';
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
import '../../widgets/status_badge.dart';
import '../../widgets/language_switch.dart';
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
              const SizedBox(width: 10),
              GestureDetector(
                onTap: onOpenProfile,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: UserAvatar(
                    name: user.name,
                    url: user.profileImageUrl,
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
            _pendingHero(context, stats.count('pending')),
            const SizedBox(height: 24),
            Text(
              context.tr('Overview'),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) => Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final card in <Widget>[
                    _StatCard(
                      label: context.tr('All requests'),
                      value: stats.enrollments.values.fold(0, (a, b) => a + b),
                      icon: Icons.assignment_outlined,
                      color: AppColors.primary,
                      onTap: () => onOpenStatus(null),
                    ),
                    _StatCard(
                      label: context.tr('Approved'),
                      value: stats.count('approved'),
                      icon: Icons.check_circle_outline,
                      color: StatusBadge.colorFor('approved'),
                      onTap: () => onOpenStatus('approved'),
                    ),
                    _StatCard(
                      label: context.tr('Rejected'),
                      value: stats.count('rejected'),
                      icon: Icons.cancel_outlined,
                      color: StatusBadge.colorFor('rejected'),
                      onTap: () => onOpenStatus('rejected'),
                    ),
                    _StatCard(
                      label: context.tr('Dropped'),
                      value: stats.count('dropped'),
                      icon: Icons.remove_circle_outline,
                      color: StatusBadge.colorFor('dropped'),
                      onTap: () => onOpenStatus('dropped'),
                    ),
                    _StatCard(
                      label: context.tr('Students'),
                      value: stats.totalStudents,
                      onTap: () => _openOverview(
                        context,
                        const ManageUsersScreen(initialRole: 'student'),
                      ),
                      icon: Icons.groups_outlined,
                      color: AppColors.muted,
                    ),
                    _StatCard(
                      label: context.tr('Active courses'),
                      value: stats.activeCourses,
                      onTap: () => _openOverview(
                        context,
                        const ManageCoursesScreen(initialStatus: 'active'),
                      ),
                      icon: Icons.menu_book_outlined,
                      color: theme.colorScheme.tertiary,
                    ),
                  ])
                    SizedBox(
                      width: (constraints.maxWidth - 12) / 2,
                      child: card,
                    ),
                ],
              ),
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
              icon: Icons.trending_up_rounded,
              color: theme.colorScheme.tertiary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _MoneyCard(
              label: context.tr('All time'),
              value: money(stats.revenueTotal),
              icon: Icons.account_balance_wallet_outlined,
              color: AppColors.primary,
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
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.line),
      ),
      child: Row(
        children: [
          for (final s in const ['pending', 'verified', 'rejected'])
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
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

  Widget _pendingHero(BuildContext context, int pending) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('Pending enrollments'),
          style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 12),
        Text(
          '$pending',
          style: Theme.of(
            context,
          ).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        if (pending > 0)
          TextButton(
            onPressed: () => onOpenStatus('pending'),
            child: Text(context.tr('Review requests')),
          )
        else
          Text(
            context.tr('No requests waiting for review.'),
            style: TextStyle(color: AppColors.muted),
          ),
      ],
    ),
  );
}

class _StatCard extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.muted, size: 22),
              ),
              const SizedBox(height: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$value',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A money amount (text), e.g. "This month  $450.00".
class _MoneyCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _MoneyCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.muted, size: 22),
            ),
            const SizedBox(height: 14),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.muted,
              ),
            ),
          ],
        ),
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
                const Icon(Icons.chevron_right, color: AppColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
