import 'package:flutter/material.dart';

import '../../widgets/app_toast.dart';

import '../../widgets/confirmation_dialog.dart';

import '../../widgets/empty_state.dart';
import '../../widgets/list_page_view.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../core/shift_style.dart';
import '../../models/course.dart';
import '../../models/schedule.dart';
import '../../services/schedule_manage_service.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/gradient_scaffold.dart';
import 'schedule_form_screen.dart';
import '../../services/course_manage_service.dart';
import '../../providers/manage_courses_provider.dart';
import 'package:provider/provider.dart';
import '../../widgets/course_card.dart' show Tag;

class ManageSchedulesScreen extends StatefulWidget {
  final Course course;
  final bool setUpFirstClass;

  const ManageSchedulesScreen({
    super.key,
    required this.course,
    this.setUpFirstClass = false,
  });

  @override
  State<ManageSchedulesScreen> createState() => _ManageSchedulesScreenState();
}

class _ManageSchedulesScreenState extends State<ManageSchedulesScreen> {
  final _service = ScheduleManageService();

  List<Schedule> _items = [];
  bool _loading = true;
  String? _error;
  late bool _published;
  bool _publishing = false;
  bool _initialSetupPending = false;

  bool get _hasReadyClass => _items.any(
    (item) =>
        item.isActive &&
        item.teacherId != null &&
        item.roomId != null &&
        item.startDate != null &&
        item.endDate != null &&
        (item.status == 'upcoming' || item.status == 'ongoing'),
  );

  @override
  void initState() {
    super.initState();
    _published = widget.course.isActive;
    _initialSetupPending = widget.setUpFirstClass;
    _load();
  }

  Future<void> _togglePublished() async {
    setState(() => _publishing = true);
    try {
      await CourseManageService().setActive(widget.course.id, !_published);
      if (!mounted) return;
      setState(() => _published = !_published);
      context.read<ManageCoursesProvider>().load();
      ScaffoldMessenger.of(context).showSnackBar(
        AppToast(_published ? 'Course published.' : 'Course saved as draft.'),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppToast(
          error is ApiException
              ? error.message
              : 'Could not update publication.',
          isError: true,
        ),
      );
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await _service.fetch(widget.course.id);
      if (!mounted) return;
      setState(() {
        _items = result;
        _loading = false;
      });
      if (_initialSetupPending) {
        _initialSetupPending = false;
        if (_items.isEmpty) await _openForm();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load schedules.';
        _loading = false;
      });
    }
  }

  Future<void> _openForm([Schedule? schedule]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ScheduleFormScreen(
          course: widget.course,
          schedule: schedule,
          isCoursePublished: _published,
        ),
      ),
    );
    if (saved == true && mounted) _load();
  }

  Future<void> _delete(Schedule s) async {
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Delete schedule?',
      message: '${s.shiftLabel} · ${s.daysText}\nThis cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );

    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);

    try {
      await _service.delete(s.id);
      messenger.showSnackBar(AppToast('Schedule deleted.'));
      _load();
    } on ApiException catch (e) {
      // e.g. 409: this schedule has enrollment history
      messenger.showSnackBar(AppToast(e.message, isError: true));
    } catch (_) {
      messenger.showSnackBar(
        AppToast('Something went wrong. Please try again.', isError: true),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GradientScaffold(
      appBar: AppBar(title: const Text('Schedules')),
      floatingActionButton: FloatingActionButton.extended(
        tooltip: 'New schedule',
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('New'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListPageView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
          header: [
            Text(
              widget.course.title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _published
                  ? (_hasReadyClass
                        ? 'Published · Open to students.'
                        : 'Add an open class to appear to students.')
                  : 'Draft · Add a class, then publish when ready.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed:
                  _publishing ||
                      _loading ||
                      _error != null ||
                      (!_published && !_hasReadyClass)
                  ? null
                  : _togglePublished,
              icon: Icon(
                _published
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
              label: Text(
                _published ? 'Move course to draft' : 'Publish course',
              ),
            ),
            const SizedBox(height: 16),
          ],
          emptyState: _error == null && !_loading && _items.isEmpty
              ? EmptyState(
                  message: 'No schedules yet',
                  description:
                      'Tap New to assign a teacher, room, class dates, and weekly timetable.',
                )
              : null,
          children: [
            if (_error != null) ...[
              ErrorBanner(_error!),
              TextButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Try again'),
              ),
            ] else if (_loading && _items.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              for (final s in _items) _card(context, s),
          ],
        ),
      ),
    );
  }

  Widget _card(BuildContext context, Schedule s) {
    final theme = Theme.of(context);
    final style = shiftStyle(s.shift);
    final ratio = s.maxCapacity > 0
        ? (s.seatsTaken / s.maxCapacity).clamp(0.0, 1.0).toDouble()
        : 0.0;
    final seatColor = s.isFull
        ? theme.colorScheme.error
        : ratio >= 0.8
        ? AppColors.muted
        : theme.colorScheme.tertiary;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openForm(s),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 4, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: style.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(style.icon, color: style.color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${s.shiftLabel} · ${s.timeText}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          s.daysText,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (v) {
                      switch (v) {
                        case 'edit':
                          _openForm(s);
                        case 'delete':
                          _delete(s);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          'Delete',
                          style: TextStyle(color: AppColors.error),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(right: 12, top: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 16,
                      runSpacing: 6,
                      children: [
                        Tag(s.statusLabel),
                        _info(context, Icons.person_outline, s.teacherName),
                        _info(
                          context,
                          Icons.meeting_room_outlined,
                          'Room ${s.roomNumber}',
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      s.dateText,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                    if (s.status == 'needs_dates')
                      const Text(
                        'Edit this class to set dates before accepting enrollments.',
                        style: TextStyle(color: AppColors.muted, fontSize: 12),
                      ),
                    const SizedBox(height: 12),
                    Text(
                      s.isFull
                          ? 'Full · ${s.maxCapacity} seats'
                          : '${s.seatsAvailable} of ${s.maxCapacity} seats available',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: seatColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 8,
                        color: seatColor,
                        backgroundColor: seatColor.withValues(alpha: 0.15),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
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
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
