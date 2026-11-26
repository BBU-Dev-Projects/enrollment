import '../../widgets/responsive_row.dart';
import '../../widgets/pagination_controls.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../models/enrollment.dart';
import '../../providers/admin_enrollments_provider.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/category_chip.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/enrollment_illustration.dart';
import '../../widgets/enrollment_note.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/note_dialog.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/user_avatar.dart';

class AdminEnrollmentsTab extends StatefulWidget {
  const AdminEnrollmentsTab({super.key});

  @override
  State<AdminEnrollmentsTab> createState() => _AdminEnrollmentsTabState();
}

class _AdminEnrollmentsTabState extends State<AdminEnrollmentsTab> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  static const _filters = <(String, String?, IconData)>[
    ('All', null, Icons.apps_rounded),
    ('Pending', 'pending', Icons.hourglass_top),
    ('Approved', 'approved', Icons.check_circle_outline),
    ('Rejected', 'rejected', Icons.cancel_outlined),
    ('Dropped', 'dropped', Icons.remove_circle_outline),
  ];

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        context.read<AdminEnrollmentsProvider>().setSearch(value.trim());
      }
    });
    setState(() {}); // show/hide the clear button
  }

  Future<void> _approve(Enrollment e) async {
    final tr = context.translations.tr;
    final note = await showNoteDialog(
      context,
      title: tr('Approve enrollment'),
      label: tr('Note (optional)'),
      confirmLabel: tr('Approve'),
    );
    if (note == null || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final error = await context.read<AdminEnrollmentsProvider>().approve(
      e.id,
      remarks: note,
    );

    messenger.showSnackBar(
      AppToast(error ?? tr('Enrollment approved.'), isError: error != null),
    );
  }

  Future<void> _reject(Enrollment e) async {
    final tr = context.translations.tr;
    final reason = await showNoteDialog(
      context,
      title: tr('Reject enrollment'),
      label: tr('Reason for student'),
      confirmLabel: tr('Reject'),
      required: true,
      destructive: true,
    );
    if (reason == null || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final error = await context.read<AdminEnrollmentsProvider>().reject(
      e.id,
      reason,
    );

    messenger.showSnackBar(
      AppToast(error ?? tr('Enrollment rejected.'), isError: error != null),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminEnrollmentsProvider>();

    return RefreshIndicator(
      onRefresh: () => context.read<AdminEnrollmentsProvider>().load(
        page: provider.requestedPage,
      ),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            sliver: SliverList.list(
              children: [
                TextField(
                  controller: _searchCtrl,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: context.tr('Search student name or email'),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: AppColors.muted,
                    ),
                    suffixIcon: _searchCtrl.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchCtrl.clear();
                              _debounce?.cancel();
                              context
                                  .read<AdminEnrollmentsProvider>()
                                  .setSearch('');
                              setState(() {});
                            },
                          ),
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      for (final f in _filters)
                        Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: CategoryChip(
                            label: context.tr(f.$1),
                            icon: f.$3,
                            color: f.$2 == null
                                ? AppColors.primary
                                : StatusBadge.colorFor(f.$2!),
                            selected: provider.status == f.$2,
                            onTap: () => context
                                .read<AdminEnrollmentsProvider>()
                                .setStatus(f.$2),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (provider.error == null &&
              !provider.isLoading &&
              provider.items.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: EmptyState(
                  illustration: const EnrollmentIllustration(),
                  message: provider.status == null && _searchCtrl.text.isEmpty
                      ? context.tr('No enrollments yet')
                      : context.tr('No enrollments found'),
                  description:
                      provider.status == null && _searchCtrl.text.isEmpty
                      ? context.tr(
                          'Student enrollment requests will appear here.',
                        )
                      : context.tr('Try another status or search.'),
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
                      onPressed: () => context
                          .read<AdminEnrollmentsProvider>()
                          .load(page: provider.requestedPage),
                      icon: const Icon(Icons.refresh),
                      label: Text(context.tr('Try again')),
                    ),
                  ],
                  if (provider.isLoading && provider.items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else ...[
                    for (final e in provider.items) _card(context, e),
                    if (provider.items.isNotEmpty)
                      PaginationControls(
                        page: provider.page,
                        lastPage: provider.lastPage,
                        isLoading: provider.isLoading,
                        onPageChanged: (page) => provider.load(page: page),
                      ),
                  ],
                ],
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
    final canApprove =
        e.status == 'pending' && (e.paymentSummary?.isFullyPaid ?? false);
    final canReject = e.status == 'pending' || e.status == 'approved';

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Student
            ResponsiveRow(
              leading: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UserAvatar(
                    name: e.student?.name ?? context.tr('Student'),
                    url: e.student?.profileImageUrl,
                    radius: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.student?.name ?? context.tr('Student'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (e.student != null)
                          Text(
                            e.student!.email,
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
              trailing: context.read<AdminEnrollmentsProvider>().status == null
                  ? StatusBadge(
                      status: e.status,
                      label: context.tr(e.statusLabel),
                    )
                  : null,
            ),
            const SizedBox(height: 12),

            const Divider(),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    (e.course?.isEnglish ?? false)
                        ? Icons.translate
                        : Icons.computer,
                    color: accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.course?.title ?? context.tr('Course'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (s != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          '${context.tr(s.shiftLabel)} · ${s.timeText}',
                          style: theme.textTheme.bodySmall,
                        ),
                        Text(
                          context.compactScheduleDays(s.days),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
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
            if (s != null || e.enrolledDate != null)
              ExpansionTile(
                key: PageStorageKey('enrollment-details-${e.id}'),
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 8),
                dense: true,
                shape: const Border(),
                collapsedShape: const Border(),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                title: Text(
                  context.tr('Class details'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.muted,
                  ),
                ),
                children: [
                  if (s != null) ...[
                    _info(context, Icons.person_outline, s.teacherName),
                    const SizedBox(height: 6),
                    _info(
                      context,
                      Icons.meeting_room_outlined,
                      context.tr('Room {0}', [s.roomNumber]),
                    ),
                    const SizedBox(height: 6),
                    _info(
                      context,
                      Icons.event_seat_outlined,
                      context.tr('{0}/{1} seats taken', [
                        s.seatsTaken,
                        s.maxCapacity,
                      ]),
                    ),
                  ],
                  if (e.enrolledDate != null) ...[
                    const SizedBox(height: 6),
                    _info(
                      context,
                      Icons.event_outlined,
                      context.tr('Requested on {0}', [e.enrolledDate]),
                    ),
                  ],
                ],
              ),
            if (e.remarks != null && e.remarks!.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              EnrollmentNote(note: e.remarks!),
            ],
            if (canApprove || canReject) ...[
              const SizedBox(height: 12),
              OverflowBar(
                alignment: MainAxisAlignment.end,
                spacing: 10,
                overflowSpacing: 8,
                children: [
                  if (canReject)
                    OutlinedButton(
                      onPressed: () => _reject(e),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: theme.colorScheme.error,
                        side: BorderSide(
                          color: theme.colorScheme.error.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                      ),
                      child: Text(context.tr('Reject')),
                    ),
                  if (canApprove)
                    FilledButton(
                      onPressed: () => _approve(e),
                      child: Text(context.tr('Approve')),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _info(BuildContext context, IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppColors.muted),
        const SizedBox(width: 6),
        Flexible(
          child: Text(text, style: Theme.of(context).textTheme.bodySmall),
        ),
      ],
    );
  }
}
