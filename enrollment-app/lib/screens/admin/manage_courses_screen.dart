import '../../widgets/paginated_list.dart';
import '../../widgets/pagination_controls.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../models/course.dart';
import '../../providers/manage_courses_provider.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/course_thumb.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/list_page_view.dart';
import 'course_content_screen.dart';
import 'course_form_screen.dart';
import 'manage_schedules_screen.dart';

class ManageCoursesScreen extends StatefulWidget {
  final String initialStatus;

  const ManageCoursesScreen({super.key, this.initialStatus = 'all'});

  @override
  State<ManageCoursesScreen> createState() => _ManageCoursesScreenState();
}

class _ManageCoursesScreenState extends State<ManageCoursesScreen> {
  final _pagination = PaginationController();

  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<ManageCoursesProvider>();
      provider.load(reset: true);
      provider.setStatus(widget.initialStatus);
    });
  }

  @override
  void dispose() {
    _pagination.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openForm([Course? course]) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => CourseFormScreen(course: course)));
    if (mounted) context.read<ManageCoursesProvider>().load();
  }

  Future<void> _openContent(Course course) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CourseContentScreen(course: course)),
    );
    if (mounted) context.read<ManageCoursesProvider>().load();
  }

  Future<void> _toggle(Course c) async {
    final tr = context.translations.tr;
    final messenger = ScaffoldMessenger.of(context);
    final error = await context.read<ManageCoursesProvider>().setActive(
      c,
      !c.isActive,
    );

    messenger.showSnackBar(
      AppToast(
        error ??
            (c.isActive
                ? tr('Course moved to draft.')
                : tr('Course published.')),
        isError: error != null,
      ),
    );
  }

  Future<void> _delete(Course c) async {
    final tr = context.translations.tr;
    final confirmed = await showConfirmationDialog(
      context,
      title: tr('Delete course?'),
      message: tr("{0}\nUsed courses are hidden to keep enrollment history.", [
        c.title,
      ]),
      confirmLabel: tr('Delete'),
      destructive: true,
    );

    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final result = await context.read<ManageCoursesProvider>().remove(c);

    messenger.showSnackBar(
      AppToast(
        result.error ?? result.message ?? tr('Done.'),
        isError: result.error != null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ManageCoursesProvider>();
    final items = provider.items;

    return GradientScaffold(
      appBar: AppBar(
        title: Text(context.tr('Courses')),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton.filled(
              tooltip: context.tr('New course'),
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add_rounded),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<ManageCoursesProvider>().load(),
        child: ListPageView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          header: [
            TextField(
              controller: _searchCtrl,
              onChanged: (v) {
                context.read<ManageCoursesProvider>().setSearch(v);
                setState(() {}); // show/hide the clear button
              },
              decoration: InputDecoration(
                hintText: context.tr('Search courses'),
                prefixIcon: Icon(Icons.search, color: AppColors.muted),
                suffixIcon: _searchCtrl.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          context.read<ManageCoursesProvider>().setSearch('');
                          setState(() {});
                        },
                      ),
              ),
            ),
          ],
          emptyState:
              provider.error == null && !provider.isLoading && items.isEmpty
              ? EmptyState(
                  message: context.tr('No courses found'),
                  description: context.tr(
                    'Create a course or try another search.',
                  ),
                )
              : null,
          footer: PaginationFooter(controller: _pagination),
          children: [
            if (provider.error != null) ...[
              ErrorBanner(provider.error!),
              TextButton.icon(
                onPressed: () => context.read<ManageCoursesProvider>().load(),
                icon: const Icon(Icons.refresh),
                label: Text(context.tr('Try again')),
              ),
            ] else if (provider.isLoading && provider.total == 0)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              PaginatedList(
                items: items,
                resetKey: (provider.status, provider.search),
                controller: _pagination,
                pageBuilder: (context, pageItems) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (provider.status == 'all')
                      for (final published in const [true, false]) ...[
                        if (pageItems.any(
                          (course) => course.isActive == published,
                        )) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 12, bottom: 12),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                published
                                    ? context.tr('Published')
                                    : context.tr('Draft'),
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                          for (final course in pageItems.where(
                            (course) => course.isActive == published,
                          ))
                            _card(context, course),
                        ],
                      ]
                    else
                      for (final c in pageItems) _card(context, c),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _card(BuildContext context, Course c) {
    final theme = Theme.of(context);
    final count = c.schedulesCount ?? 0;
    final scheduleText = count == 0
        ? context.tr('No schedules')
        : '$count ${count == 1 ? context.tr('schedule') : context.tr('schedules')}';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openForm(c),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Opacity(
                    opacity: c.isActive ? 1 : 0.5,
                    child: CourseThumb(
                      category: c.category,
                      url: c.thumbnailUrl,
                      width: 60,
                      height: 60,
                      accent: AppColors.muted,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${context.tr(c.categoryLabel)} · ${context.tr(c.level)}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            Text(
                              c.feeText,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              scheduleText,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: context.tr('Course actions'),
                    onSelected: (v) {
                      switch (v) {
                        case 'edit':
                          _openForm(c);
                        case 'schedules':
                          Navigator.of(context)
                              .push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ManageSchedulesScreen(course: c),
                                ),
                              )
                              .then((_) {
                                // schedule counts may have changed
                                if (mounted) {
                                  // ignore: use_build_context_synchronously
                                  context.read<ManageCoursesProvider>().load();
                                }
                              });
                        case 'content':
                          _openContent(c);
                        case 'toggle':
                          _toggle(c);
                        case 'delete':
                          _delete(c);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text(context.tr('Edit')),
                      ),
                      PopupMenuItem(
                        value: 'schedules',
                        child: Text(context.tr('Manage schedules')),
                      ),
                      PopupMenuItem(
                        value: 'content',
                        child: Text(context.tr('Lessons & materials')),
                      ),
                      PopupMenuItem(
                        value: 'toggle',
                        child: Text(
                          c.isActive
                              ? context.tr('Move to draft')
                              : context.tr('Publish course'),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          context.tr('Delete'),
                          style: TextStyle(color: AppColors.error),
                        ),
                      ),
                    ],
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: const Icon(Icons.more_horiz_rounded, size: 20),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: OutlinedButton.icon(
                  onPressed: () => _openContent(c),
                  icon: const Icon(Icons.upload_file_outlined, size: 20),
                  label: Text(
                    context.tr('Lessons & materials'),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
