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
        _heading(context, context.tr('Daily work')),
        _ManageCard(
          icon: Icons.payments_outlined,
          title: context.tr('Payments'),
          subtitle: context.tr('Review receipts and payments'),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ManagePaymentsScreen()),
          ),
        ),
        _ManageCard(
          icon: Icons.campaign_outlined,
          title: context.tr('Announcements'),
          subtitle: context.tr('Share news with students'),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const ManageAnnouncementsScreen(),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _heading(context, context.tr('Class setup')),
        if (isAdmin)
          _ManageCard(
            icon: Icons.category_outlined,
            title: context.tr('Categories'),
            subtitle: context.tr('Organize course categories'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ManageCategoriesScreen()),
            ),
          ),
        Padding(
          padding: EdgeInsets.only(bottom: 16),
          child: Text(
            context.tr(
              'Set up teachers and rooms, create a course, then add dated classes and publish.',
            ),
            style: TextStyle(color: AppColors.muted, fontSize: 12, height: 1.5),
          ),
        ),
        for (final kind in SchoolResourceKind.values)
          _ManageCard(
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
        _ManageCard(
          icon: Icons.menu_book_outlined,
          title: context.tr('Courses'),
          subtitle: context.tr('Create courses, then add schedules'),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ManageCoursesScreen()),
          ),
        ),
        if (isAdmin) ...[
          const SizedBox(height: 12),
          _heading(context, context.tr('Administration')),
          _ManageCard(
            icon: Icons.people_outline,
            title: context.tr('Users'),
            subtitle: context.tr('Manage accounts and access'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ManageUsersScreen()),
            ),
          ),
        ],
      ],
    );
  }

  Widget _heading(BuildContext context, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      label,
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    ),
  );
}

class _ManageCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ManageCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: AppColors.muted, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
