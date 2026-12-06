import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../models/enrollment.dart';
import '../../providers/enrollments_provider.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/category_chip.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/enrollment_note.dart';
import '../../widgets/enrollment_illustration.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/paginated_list.dart';
import '../../widgets/pagination_controls.dart';
import '../../widgets/responsive_row.dart';
import '../../widgets/scrollable_chip_row.dart';
import '../../widgets/status_badge.dart';
import 'course_materials_screen.dart';
import 'pay_screen.dart';
import 'payment_history_screen.dart';

class MyEnrollmentsTab extends StatefulWidget {
  final VoidCallback? onBrowseCourses;

  const MyEnrollmentsTab({super.key, this.onBrowseCourses});

  @override
  State<MyEnrollmentsTab> createState() => _MyEnrollmentsTabState();
}

class _MyEnrollmentsTabState extends State<MyEnrollmentsTab> {
  final _pagination = PaginationController();

  @override
  void dispose() {
    _pagination.dispose();
    super.dispose();
  }

  String? _filter; // null = all

  static const _filters = <(String, String?, IconData)>[
    ('All', null, Icons.apps_rounded),
    ('Pending', 'pending', Icons.hourglass_top),
    ('Approved', 'approved', Icons.check_circle_outline),
    ('Rejected', 'rejected', Icons.cancel_outlined),
    ('Dropped', 'dropped', Icons.remove_circle_outline),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<EnrollmentsProvider>().load(reset: true);
    });
  }

  Future<void> _drop(Enrollment e) async {
    final tr = context.translations.tr;
    final confirmed = await showConfirmationDialog(
      context,
      title: tr('Drop course?'),
      message: tr("Leave {0} and release your seat?", [
        e.course?.title ?? tr('this course'),
      ]),
      confirmLabel: tr('Drop'),
      destructive: true,
    );

    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final error = await context.read<EnrollmentsProvider>().drop(e.id);

    messenger.showSnackBar(
      AppToast(error ?? tr('Enrollment dropped.'), isError: error != null),
    );
  }

  Future<void> _pay(Enrollment e) async {
    final paid = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => PayScreen(enrollment: e)));
    if (paid == true && mounted) {
      context.read<EnrollmentsProvider>().load();
    }
  }

  Future<void> _history(Enrollment e) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PaymentHistoryScreen(enrollment: e)),
    );
    if (mounted) context.read<EnrollmentsProvider>().load();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EnrollmentsProvider>();
    final items = _filter == null
        ? provider.items
        : provider.items.where((e) => e.status == _filter).toList();

    return RefreshIndicator(
      onRefresh: () => context.read<EnrollmentsProvider>().load(),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (provider.items.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              sliver: SliverList.list(
                children: [
                  ScrollableChipRow(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    children: [
                      for (final f in _filters)
                        CategoryChip(
                          label: context.tr(f.$1),
                          icon: f.$3,
                          color: f.$2 == null
                              ? AppColors.primary
                              : StatusBadge.colorFor(f.$2!),
                          selected: _filter == f.$2,
                          onTap: () => setState(() => _filter = f.$2),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          if (provider.error == null && !provider.isLoading && items.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: EmptyState(
                  message: provider.items.isEmpty
                      ? context.tr('No enrollments yet.')
                      : context.tr('No enrollments with this status.'),
                  illustration: provider.items.isEmpty
                      ? const EnrollmentIllustration()
                      : null,
                  description: provider.items.isEmpty
                      ? context.tr('Find your first course.')
                      : context.tr('Try another status.'),
                  actionLabel: provider.items.isEmpty
                      ? null
                      : context.tr('Show all enrollments'),
                  onAction: provider.items.isEmpty
                      ? null
                      : () => setState(() => _filter = null),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              sliver: SliverList.list(
                children: [
                  if (provider.error != null) ...[
                    ErrorBanner(provider.error!),
                    TextButton.icon(
                      onPressed: () =>
                          context.read<EnrollmentsProvider>().load(),
                      icon: const Icon(Icons.refresh),
                      label: Text(context.tr('Try again')),
                    ),
                  ] else if (provider.isLoading && provider.items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else
                    PaginatedList(
                      items: items,
                      resetKey: _filter,
                      controller: _pagination,
                      itemBuilder: (context, e) => _card(context, e),
                    ),
                ],
              ),
            ),
          if (items.isNotEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  child: PaginationFooter(controller: _pagination),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, Enrollment e) {
    final theme = Theme.of(context);
    final s = e.schedule;
    final accent = AppColors.muted;
    final requestedDate = DateTime.tryParse(e.enrolledDate ?? '');

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ResponsiveRow(
              leading: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      (e.course?.isEnglish ?? false)
                          ? Icons.translate
                          : Icons.computer,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.course?.title ?? context.tr("Course #{0}", [e.id]),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (s != null) ...[
                          Text(
                            '${context.tr(s.shiftLabel)} · ${s.timeText}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                          Text(
                            context.compactScheduleDays(s.days),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              trailing: _filter == null
                  ? StatusBadge(
                      status: e.status,
                      label: context.tr(e.statusLabel),
                    )
                  : null,
            ),
            if (s != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Tooltip(
                      message: s.teacherName,
                      child: _info(
                        context,
                        Icons.person_outline,
                        s.teacherName,
                        maxLines: 1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Tooltip(
                        message: context.tr('Room {0}', [s.roomNumber]),
                        child: _info(
                          context,
                          Icons.meeting_room_outlined,
                          context.tr('Room {0}', [s.roomNumber]),
                          maxLines: 1,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            const Divider(),
            const SizedBox(height: 10),
            Text(
              context.tr(e.nextStepTitle),
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              context.tr(
                e.canPay
                    ? 'Pay at school or with ABA PayWay.'
                    : e.nextStepMessage,
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.muted,
                height: 1.4,
              ),
            ),
            if (e.enrolledDate != null) ...[
              const SizedBox(height: 8),
              Text(
                context.tr('Requested on {0}', [
                  requestedDate == null
                      ? e.enrolledDate
                      : MaterialLocalizations.of(
                          context,
                        ).formatShortDate(requestedDate),
                ]),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                ),
              ),
            ],
            if (e.remarks != null && e.remarks!.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              EnrollmentNote(note: e.remarks!),
            ],
            if (e.canPay ||
                e.payments.isNotEmpty ||
                e.canDrop ||
                (e.status == 'approved' && e.course != null)) ...[
              const SizedBox(height: 8),
              _actions(context, e),
            ],
          ],
        ),
      ),
    );
  }

  Widget _actions(BuildContext context, Enrollment enrollment) {
    final error = Theme.of(context).colorScheme.error;
    final secondaryStyle = OutlinedButton.styleFrom(
      minimumSize: const Size(0, 48),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (enrollment.status == 'approved' && enrollment.course != null) ...[
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) =>
                    CourseMaterialsScreen(course: enrollment.course!),
              ),
            ),
            icon: const Icon(Icons.folder_open_rounded),
            label: Text(
              context.tr('Class materials'),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (enrollment.canPay) ...[
          FilledButton.icon(
            onPressed: () => _pay(enrollment),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            icon: const Icon(Icons.payments_rounded),
            label: Text(
              context.tr('Make payment'),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (enrollment.payments.isNotEmpty || enrollment.canDrop)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (enrollment.payments.isNotEmpty)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _history(enrollment),
                      style: secondaryStyle,
                      icon: const Icon(Icons.receipt_long_outlined, size: 16),
                      label: Text(
                        context.tr('Payment history'),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                if (enrollment.payments.isNotEmpty && enrollment.canDrop)
                  const SizedBox(width: 8),
                if (enrollment.canDrop)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _drop(enrollment),
                      style: secondaryStyle.copyWith(
                        foregroundColor: WidgetStatePropertyAll(error),
                        side: WidgetStatePropertyAll(
                          BorderSide(color: error.withValues(alpha: 0.5)),
                        ),
                      ),
                      icon: const Icon(Icons.cancel_outlined, size: 16),
                      label: Text(
                        context.tr('Cancel'),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _info(
    BuildContext context,
    IconData icon,
    String text, {
    int? maxLines,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppColors.muted),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            maxLines: maxLines,
            overflow: maxLines == null ? null : TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}
