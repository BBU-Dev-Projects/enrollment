import 'dart:async';

import '../../widgets/paginated_list.dart';
import '../../widgets/pagination_controls.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../core/greeting.dart';
import '../../providers/auth_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../widgets/category_chip.dart';
import '../../widgets/course_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/enrollment_illustration.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/language_switch.dart';
import '../../widgets/scrollable_chip_row.dart';
import '../../widgets/theme_mode_switch.dart';
import '../../widgets/user_avatar.dart';
import 'announcements_screen.dart';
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
  final _pagination = PaginationController();
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final catalog = context.read<CatalogProvider>();
      final studentId = context.read<AuthProvider>().user?.id;
      if (studentId != null) catalog.setStudent(studentId);
      catalog.refresh();
    });
  }

  @override
  void dispose() {
    _pagination.dispose();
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

  Future<void> _openAnnouncements() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const AnnouncementsScreen()));
    if (mounted) context.read<CatalogProvider>().refreshAnnouncements();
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
                            context.tr(timeGreeting(DateTime.now())),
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
                    const SizedBox(width: 8),
                    const LanguageSwitch(),
                    const SizedBox(width: 2),
                    const ThemeModeSwitch(),
                    const SizedBox(width: 2),
                    IconButton(
                      tooltip: context.tr('Announcements'),
                      onPressed: _openAnnouncements,
                      icon: Badge.count(
                        count: catalog.unreadAnnouncementsCount,
                        isLabelVisible: catalog.unreadAnnouncementsCount > 0,
                        child: const Icon(Icons.notifications_none_rounded),
                      ),
                    ),
                    IconButton(
                      tooltip: context.tr('Open profile'),
                      onPressed: widget.onOpenProfile,
                      padding: const EdgeInsets.all(4),
                      icon: UserAvatar(
                        name: user.name,
                        url: user.profileImageUrl,
                        role: user.role,
                        gender: user.gender,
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
                    hintText: context.tr('Search courses'),
                    prefixIcon: Icon(Icons.search, color: AppColors.muted),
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
                  ScrollableChipRow(
                    children: [
                      CategoryChip(
                        label: context.tr('All'),
                        icon: Icons.apps_rounded,
                        selected: catalog.category == null,
                        onTap: () =>
                            context.read<CatalogProvider>().setCategory(null),
                      ),
                      for (final category in catalog.categories)
                        CategoryChip(
                          label: catalog.categoryLabel(category),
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

                // ---- Courses ----
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr('Courses'),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (!catalog.isLoading && catalog.courses.isNotEmpty)
                      Text(
                        context.tr("{0} available", [catalog.courses.length]),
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
                  message: context.tr('No courses found'),
                  description: context.tr('Check back soon for new courses.'),
                  illustration: EnrollmentIllustration(),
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
                      label: Text(context.tr('Try again')),
                    ),
                  ] else if (catalog.isLoading && catalog.courses.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else
                    PaginatedList(
                      items: catalog.courses,
                      resetKey: (catalog.category, catalog.search),
                      controller: _pagination,
                      itemBuilder: (context, course) => CourseCard(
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
                    ),
                ],
              ),
            ),
          if (catalog.courses.isNotEmpty)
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
}
