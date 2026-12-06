import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../models/school_resource.dart';
import '../../providers/auth_provider.dart';
import 'manage_announcements_screen.dart';
import 'manage_categories_screen.dart';
import 'manage_courses_screen.dart';
import 'manage_payments_screen.dart';
import 'manage_school_resources_screen.dart';
import 'manage_users_screen.dart';

class ManageTab extends StatelessWidget {
  const ManageTab({super.key});

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().user?.role == 'admin';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        _intro(context),
        _heading(context, context.tr('Daily work')),
        _panel([
          _ManageRow(
            icon: Icons.payments_outlined,
            title: context.tr('Payments'),
            subtitle: context.tr('Review receipts and payments'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ManagePaymentsScreen()),
            ),
          ),
          _ManageRow(
            icon: Icons.campaign_outlined,
            title: context.tr('Announcements'),
            subtitle: context.tr('Share news with students'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const ManageAnnouncementsScreen(),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 24),
        _heading(context, context.tr('Class setup')),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            context.tr(
              'Set up teachers and rooms, create a course, then add dated classes and publish.',
            ),
            style: TextStyle(color: AppColors.muted, fontSize: 12, height: 1.5),
          ),
        ),
        _panel([
          if (isAdmin)
            _ManageRow(
              icon: Icons.category_outlined,
              title: context.tr('Categories'),
              subtitle: context.tr('Organize course categories'),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ManageCategoriesScreen(),
                ),
              ),
            ),
          for (final kind in SchoolResourceKind.values)
            _ManageRow(
              icon: kind == SchoolResourceKind.teacher
                  ? Icons.person_outline
                  : Icons.meeting_room_outlined,
              title: context.tr(kind.plural),
              subtitle: kind == SchoolResourceKind.teacher
                  ? context.tr('Teaching profiles for class schedules')
                  : context.tr('Manage rooms and capacity'),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ManageSchoolResourcesScreen(kind: kind),
                ),
              ),
            ),
          _ManageRow(
            icon: Icons.menu_book_outlined,
            title: context.tr('Courses'),
            subtitle: context.tr('Create courses, then add schedules'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ManageCoursesScreen()),
            ),
          ),
        ]),
        if (isAdmin) ...[
          const SizedBox(height: 24),
          _heading(context, context.tr('Administration')),
          _panel([
            _ManageRow(
              icon: Icons.people_outline,
              title: context.tr('Users'),
              subtitle: context.tr('Manage accounts and access'),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ManageUsersScreen()),
              ),
            ),
          ]),
        ],
      ],
    );
  }

  Widget _intro(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surface, AppColors.background],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -16,
            bottom: -26,
            child: Icon(
              Icons.school_outlined,
              size: 118,
              color: AppColors.ink.withValues(alpha: 0.05),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Icon(
                    Icons.space_dashboard_outlined,
                    size: 22,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    context.tr('School workspace'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _heading(BuildContext context, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      label,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: AppColors.muted,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
      ),
    ),
  );

  Widget _panel(List<Widget> rows) => Material(
    color: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: AppColors.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          rows[i],
          if (i < rows.length - 1)
            const Divider(height: 1, indent: 68, endIndent: 16),
        ],
      ],
    ),
  );
}

class _ManageRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ManageRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.surface, AppColors.background],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.line),
              ),
              child: Icon(icon, size: 20, color: AppColors.ink),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
