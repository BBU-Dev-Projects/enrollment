import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../models/course.dart';
import '../../models/schedule.dart';
import '../../providers/enrollments_provider.dart';
import '../../services/course_service.dart';
import '../../services/enrollment_service.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/course_outline.dart';
import '../../widgets/course_thumb.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/enrollment_confirmation_dialog.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/paginated_list.dart';
import '../../widgets/schedule_card.dart';
import 'course_materials_screen.dart';
import 'pay_screen.dart';

class CourseDetailScreen extends StatefulWidget {
  /// The summary from the list; the full course (with schedules) is loaded here.
  final Course course;

  const CourseDetailScreen({super.key, required this.course});

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  final _courses = CourseService();
  final _enrollments = EnrollmentService();

  late Future<Course> _future;
  int? _enrollingId;

  @override
  void initState() {
    super.initState();
    _future = _courses.fetchCourse(widget.course.id);
  }

  void _reload() {
    setState(() => _future = _courses.fetchCourse(widget.course.id));
  }

  Future<void> _enroll(Course course, Schedule schedule) async {
    final tr = context.translations.tr;
    final confirmed = await showEnrollmentConfirmationDialog(
      context,
      course: course,
      schedule: schedule,
    );

    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final myEnrollments = context.read<EnrollmentsProvider>();
    setState(() => _enrollingId = schedule.id);

    try {
      final enrollment = await _enrollments.enroll(schedule.id);
      await myEnrollments.load();
      if (!mounted) return;
      setState(() => _enrollingId = null);
      messenger.showSnackBar(AppToast(tr('Enrollment submitted.')));
      if (enrollment.canPay) {
        await Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => PayScreen(enrollment: enrollment)),
        );
        if (!mounted) return;
        await myEnrollments.load();
        if (!mounted) return;
      } else {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(tr(enrollment.nextStepTitle)),
            content: Text(tr(enrollment.nextStepMessage)),
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(tr('View enrollments')),
              ),
            ],
          ),
        );
        if (!mounted) return;
      }
      Navigator.of(context).pop(true);
      return;
    } on ApiException catch (e) {
      messenger.showSnackBar(AppToast(e.message, isError: true));
    } catch (_) {
      messenger.showSnackBar(
        AppToast(tr('Something went wrong. Please try again.'), isError: true),
      );
    }

    if (!mounted) return;
    setState(() {
      _enrollingId = null;
      _future = _courses.fetchCourse(widget.course.id); // refresh seat counts
    });
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('Course details'))),
      body: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: FutureBuilder<Course>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              final err = snapshot.error;
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ErrorBanner(
                        err is ApiException
                            ? err.message
                            : context.tr('Could not load this course.'),
                      ),
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: _reload,
                        icon: const Icon(Icons.refresh),
                        label: Text(context.tr('Try again')),
                      ),
                    ],
                  ),
                ),
              );
            }

            return _buildContent(context, snapshot.data!);
          },
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, Course course) {
    final theme = Theme.of(context);
    final mine = context.watch<EnrollmentsProvider>().items.where(
      (item) => item.course?.id == course.id,
    );
    final enrolled = mine.any((item) => item.canDrop);
    final approved = mine.any((item) => item.status == 'approved');

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        _hero(context, course),
        if (enrolled) ...[
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).pop(true),
            icon: const Icon(Icons.assignment_outlined),
            label: Text(context.tr('View my enrollment')),
          ),
        ],
        const SizedBox(height: 24),
        Text(
          context.tr('About this course'),
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              course.description.isEmpty
                  ? context.tr('No description yet.')
                  : course.description,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 24),
        _sectionTitle(context, context.tr("What's included")),
        _includes(context, course),
        if (course.learningOutcomes.isNotEmpty) ...[
          const SizedBox(height: 24),
          _sectionTitle(context, context.tr("What you'll learn")),
          _outcomes(context, course),
        ],
        if (course.lessons.isNotEmpty) ...[
          const SizedBox(height: 24),
          _sectionTitle(context, context.tr('Course outline')),
          if (approved) ...[
            FilledButton.icon(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => CourseMaterialsScreen(course: course),
                ),
              ),
              icon: const Icon(Icons.folder_open_rounded),
              label: Text(context.tr('Open class materials')),
            ),
            const SizedBox(height: 12),
          ] else
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 16,
                    color: AppColors.muted,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      context.tr(
                        'Files and videos unlock after your enrollment is approved.',
                      ),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          CourseOutline(lessons: course.lessons),
        ],
        const SizedBox(height: 24),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Text(
              context.tr('Choose a schedule'),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              context.tr("{0} open", [
                course.schedules
                    .where((schedule) => schedule.isEnrollable)
                    .length,
              ]),
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (course.schedules.isEmpty)
          EmptyState(
            icon: Icons.event_busy_outlined,
            message: context.tr('No open classes'),
            description: context.tr(
              'Choose another course or check back later.',
            ),
            actionLabel: context.tr('Back to courses'),
            onAction: () => Navigator.of(context).maybePop(),
          )
        else
          PaginatedList(
            items: course.schedules,
            resetKey: course.id,
            itemBuilder: (context, s) => _scheduleCard(context, course, s),
          ),
      ],
    );
  }

  Widget _hero(BuildContext context, Course course) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (course.thumbnailUrl != null) ...[
              CourseThumb(
                category: course.category,
                url: course.thumbnailUrl,
                width: double.infinity,
                height: 160,
              ),
              const SizedBox(height: 20),
            ],
            Text(course.title, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 14),
            Text(
              '${context.tr(course.categoryLabel)} · ${context.tr(course.level)} · ${context.courseDuration(course.durationMonths)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              children: [
                Text(course.feeText, style: theme.textTheme.headlineSmall),
                Text(
                  context.tr('per course'),
                  style: TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ],
            ),
            if (course.previewVideoUrl != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _openPreview(course.previewVideoUrl!),
                icon: const Icon(Icons.play_circle_outline_rounded),
                label: Text(context.tr('Watch preview')),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _openPreview(String url) async {
    final tr = context.translations.tr;
    final messenger = ScaffoldMessenger.of(context);
    final uri = Uri.tryParse(url);
    final opened =
        uri != null &&
        await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened) {
      messenger.showSnackBar(
        AppToast(tr('Could not open this material.'), isError: true),
      );
    }
  }

  Widget _sectionTitle(BuildContext context, String title) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      title,
      style: Theme.of(
        context,
      ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
  );

  /// Editable benefits followed by facts derived from the course content.
  Widget _includes(BuildContext context, Course course) {
    final lessons = course.lessonsCount ?? course.lessons.length;
    final materials = course.materialsCount ?? 0;
    final facts = <(IconData, String)>[
      (
        Icons.calendar_month_outlined,
        context.courseDuration(course.durationMonths),
      ),
      if (lessons > 0)
        (
          Icons.menu_book_outlined,
          lessons == 1
              ? context.tr('1 lesson')
              : context.tr('{0} lessons', [lessons]),
        ),
      if (materials > 0)
        (
          Icons.folder_open_outlined,
          materials == 1
              ? context.tr('1 file or video')
              : context.tr('{0} files and videos', [materials]),
        ),
      if (course.hasCertificate)
        (
          Icons.workspace_premium_outlined,
          context.tr('Certificate of completion'),
        ),
    ];
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final item in course.includedItems)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.check_circle_rounded,
                        size: 18,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        item,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (course.includedItems.isNotEmpty) ...[
              const Divider(),
              const SizedBox(height: 12),
            ],
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (icon, label) in facts)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 16, color: AppColors.muted),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            label,
                            strutStyle: const StrutStyle(
                              fontFamily: 'NotoSansKhmer',
                              fontSize: 12,
                              forceStrutHeight: true,
                            ),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _outcomes(BuildContext context, Course course) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        children: [
          for (final outcome in course.learningOutcomes)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      outcome,
                      style: const TextStyle(fontSize: 14, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );

  Widget _scheduleCard(BuildContext context, Course course, Schedule s) {
    final enrolling = _enrollingId == s.id;
    final enrolled = context.read<EnrollmentsProvider>().items.any(
      (item) => item.course?.id == course.id && item.canDrop,
    );

    return ScheduleCard(
      schedule: s,
      action: FilledButton(
        onPressed: (enrolled || !s.isEnrollable || _enrollingId != null)
            ? null
            : () => _enroll(course, s),
        child: enrolling
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                enrolled
                    ? context.tr('Already enrolled')
                    : s.isFull
                    ? context.tr('Full')
                    : s.isEnrollable
                    ? (course.fee > 0
                          ? context.tr('Enroll & pay')
                          : context.tr('Enroll now'))
                    : context.tr(s.statusLabel),
              ),
      ),
    );
  }
}
