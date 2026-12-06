import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../models/course.dart';
import '../../models/schedule.dart';
import '../../providers/manage_courses_provider.dart';
import '../../services/course_manage_service.dart';
import '../../services/schedule_manage_service.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/list_page_view.dart';
import '../../widgets/card_menu_button.dart';
import '../../widgets/paginated_list.dart';
import '../../widgets/pagination_controls.dart';
import '../../widgets/schedule_card.dart';
import 'course_content_screen.dart';
import 'schedule_form_screen.dart';

class ManageSchedulesScreen extends StatefulWidget {
  final Course course;
  final bool setUpFirstClass;
  final bool courseSetup;

  const ManageSchedulesScreen({
    super.key,
    required this.course,
    this.setUpFirstClass = false,
    this.courseSetup = false,
  });

  @override
  State<ManageSchedulesScreen> createState() => _ManageSchedulesScreenState();
}

class _ManageSchedulesScreenState extends State<ManageSchedulesScreen> {
  final _pagination = PaginationController();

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
    final tr = context.translations.tr;
    setState(() => _publishing = true);
    try {
      await CourseManageService().setActive(widget.course.id, !_published);
      if (!mounted) return;
      setState(() => _published = !_published);
      context.read<ManageCoursesProvider>().load();
      ScaffoldMessenger.of(context).showSnackBar(
        AppToast(
          _published ? tr('Course published.') : tr('Course saved as draft.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppToast(
          error is ApiException
              ? error.message
              : tr('Could not update publication.'),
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
        _error = context.tr('Could not load schedules.');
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
          courseSetup: widget.courseSetup,
        ),
      ),
    );
    if (saved == true && mounted) _load();
  }

  Future<void> _delete(Schedule s) async {
    final tr = context.translations.tr;
    final confirmed = await showConfirmationDialog(
      context,
      title: tr('Delete schedule?'),
      message: tr("{0} · {1}\nThis cannot be undone.", [
        tr(s.shiftLabel),
        context.scheduleDays(s.days),
      ]),
      confirmLabel: tr('Delete'),
      destructive: true,
    );

    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);

    try {
      await _service.delete(s.id);
      messenger.showSnackBar(AppToast(tr('Schedule deleted.')));
      _load();
    } on ApiException catch (e) {
      // e.g. 409: this schedule has enrollment history
      messenger.showSnackBar(AppToast(e.message, isError: true));
    } catch (_) {
      messenger.showSnackBar(
        AppToast(tr('Something went wrong. Please try again.'), isError: true),
      );
    }
  }

  Widget _courseMenu() {
    final canPublish =
        !_loading && _error == null && (_published || _hasReadyClass);
    return PopupMenuButton<String>(
      tooltip: context.tr('Course actions'),
      enabled: !_publishing,
      icon: _publishing
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.more_horiz),
      onSelected: (_) => _togglePublished(),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 'publication',
          enabled: canPublish,
          child: Row(
            children: [
              Icon(
                _published
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  context.tr(_published ? 'Move to draft' : 'Publish course'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _pagination.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GradientScaffold(
      appBar: AppBar(
        title: Text(
          context.tr(widget.courseSetup ? 'Class setup' : 'Schedules'),
        ),
        actions: [_courseMenu(), const SizedBox(width: 8)],
      ),
      floatingActionButton: FloatingActionButton.extended(
        tooltip: context.tr('New schedule'),
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: Text(context.tr('New')),
      ),
      body: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListPageView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
            header: [
              LayoutBuilder(
                builder: (context, constraints) => Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        widget.course.title,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth / 2,
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _published
                              ? const Color(0xFF15803D)
                              : const Color(0xFFC05600),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          context.tr(_published ? 'Published' : 'Draft'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.courseSetup && _items.isNotEmpty
                    ? context.tr('Choose a class to edit, or add a new class.')
                    : _published
                    ? (_hasReadyClass
                          ? context.tr('Open to students.')
                          : context.tr(
                              'Add an open class to appear to students.',
                            ))
                    : context.tr('Add a class, then publish when ready.'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => CourseContentScreen(course: widget.course),
                  ),
                ),
                icon: const Icon(Icons.upload_file_outlined),
                label: Text(
                  context.tr('Lessons & materials'),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 16),
            ],
            emptyState: _error == null && !_loading && _items.isEmpty
                ? EmptyState(
                    message: context.tr('No schedules yet'),
                    description: context.tr(
                      'Tap New to assign a teacher, room, class dates, and weekly timetable.',
                    ),
                  )
                : null,
            footer: PaginationFooter(controller: _pagination),
            children: [
              if (_error != null) ...[
                ErrorBanner(_error!),
                TextButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh),
                  label: Text(context.tr('Try again')),
                ),
              ] else if (_loading && _items.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                PaginatedList(
                  items: _items,
                  resetKey: widget.course.id,
                  controller: _pagination,
                  itemBuilder: (context, s) => _card(context, s),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, Schedule s) => ScheduleCard(
    schedule: s,
    onTap: () => _openForm(s),
    showDateHint: true,
    trailing: CardMenuButton<String>(
      tooltip: context.tr('Class actions'),
      onSelected: (v) {
        switch (v) {
          case 'edit':
            _openForm(s);
          case 'delete':
            _delete(s);
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: 'edit', child: Text(context.tr('Edit'))),
        PopupMenuItem(
          value: 'delete',
          child: Text(
            context.tr('Delete'),
            style: TextStyle(color: AppColors.error),
          ),
        ),
      ],
    ),
  );
}
