import 'dart:async';

import 'package:flutter/material.dart';

import '../../widgets/empty_state.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/greeting.dart';
import '../../models/announcement.dart';
import '../../providers/auth_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../widgets/category_chip.dart';
import '../../widgets/course_card.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/user_avatar.dart';
import 'course_detail_screen.dart';

class CoursesTab extends StatefulWidget {
  /// Called when the avatar in the header is tapped.
  final VoidCallback? onOpenProfile;
  final VoidCallback? onOpenEnrollments;

  const CoursesTab({super.key, this.onOpenProfile, this.onOpenEnrollments});

  @override
  State<CoursesTab> createState() => _CoursesTabState();
}

class _CoursesTabState extends State<CoursesTab> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<CatalogProvider>().refresh();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) context.read<CatalogProvider>().setSearch(value.trim());
    });
    setState(() {}); // show/hide the clear button
  }

  void _showAnnouncement(Announcement a) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(a.title),
        content: SingleChildScrollView(child: Text(a.content)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null) return const SizedBox.shrink();

    final catalog = context.watch<CatalogProvider>();
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: () => context.read<CatalogProvider>().refresh(),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            sliver: SliverList.list(
              children: [
                // ---- Greeting ----
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            timeGreeting(DateTime.now()),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    IconButton(
                      tooltip: 'Open profile',
                      onPressed: widget.onOpenProfile,
                      padding: const EdgeInsets.all(4),
                      icon: UserAvatar(
                        name: user.name,
                        url: user.profileImageUrl,
                        radius: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // ---- Search ----
                TextField(
                  controller: _searchCtrl,
                  onChanged: _onSearchChanged,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search courses',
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
                              context.read<CatalogProvider>().setSearch('');
                              setState(() {});
                            },
                          ),
                  ),
                ),
                const SizedBox(height: 16),

                // Categories come from the available courses.
                if (catalog.categories.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      CategoryChip(
                        label: 'All',
                        icon: Icons.apps_rounded,
                        selected: catalog.category == null,
                        onTap: () =>
                            context.read<CatalogProvider>().setCategory(null),
                      ),
                      for (final category in catalog.categories)
                        CategoryChip(
                          label:
                              category[0].toUpperCase() + category.substring(1),
                          icon: category == 'computer'
                              ? Icons.computer_outlined
                              : category == 'english'
                              ? Icons.translate
                              : Icons.school_outlined,
                          selected: catalog.category == category,
                          onTap: () => context
                              .read<CatalogProvider>()
                              .setCategory(category),
                        ),
                    ],
                  ),

                // ---- Announcements ----
                if (catalog.announcements.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text(
                    'Announcements',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 132,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      itemCount: catalog.announcements.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: 12),
                      itemBuilder: (context, i) =>
                          _announcementCard(context, catalog.announcements[i]),
                    ),
                  ),
                ],

                // ---- Courses ----
                const SizedBox(height: 24),
                Row(
                  children: [
                    Text(
                      'Courses',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    if (!catalog.isLoading && catalog.courses.isNotEmpty)
                      Text(
                        '${catalog.courses.length} available',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
          if (catalog.error == null &&
              !catalog.isLoading &&
              catalog.courses.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: EmptyState(
                  message: 'No courses found.',
                  icon: Icons.school_outlined,
                  description:
                      _searchCtrl.text.isNotEmpty || catalog.category != null
                      ? 'Try another search or clear your filters.'
                      : 'New courses will appear here when they are available.',
                  actionLabel: 'Clear filters',
                  onAction:
                      _searchCtrl.text.isNotEmpty || catalog.category != null
                      ? () async {
                          _searchCtrl.clear();
                          _debounce?.cancel();
                          final provider = context.read<CatalogProvider>();
                          await provider.setSearch('');
                          await provider.setCategory(null);
                        }
                      : null,
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              sliver: SliverList.list(
                children: [
                  if (catalog.error != null) ...[
                    ErrorBanner(catalog.error!),
                    TextButton.icon(
                      onPressed: () =>
                          context.read<CatalogProvider>().refresh(),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Try again'),
                    ),
                  ] else if (catalog.isLoading && catalog.courses.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else
                    for (final course in catalog.courses)
                      CourseCard(
                        course: course,
                        onTap: () async {
                          final enrolled = await Navigator.of(context)
                              .push<bool>(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      CourseDetailScreen(course: course),
                                ),
                              );
                          if (enrolled == true && mounted) {
                            widget.onOpenEnrollments?.call();
                          }
                        },
                      ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _announcementCard(BuildContext context, Announcement a) {
    final theme = Theme.of(context);

    return SizedBox(
      width: 260,
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.line),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _showAnnouncement(a),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.surface,
                      ),
                      child: const Icon(
                        Icons.campaign_rounded,
                        size: 20,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        a.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Text(
                    a.content,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
