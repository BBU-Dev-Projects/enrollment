import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_localizations.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/enrollments_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/gradient_background.dart';
import '../../widgets/pill_nav_bar.dart';
import 'courses_tab.dart';
import 'my_enrollments_tab.dart';
import 'profile_tab.dart';

class StudentHomeScreen extends StatefulWidget {
  const StudentHomeScreen({super.key});

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen>
    with WidgetsBindingObserver {
  int _index = 0;

  static const _titles = ['', 'My enrollments', 'Profile'];

  static const _items = [
    PillNavItem(
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
      label: 'Home',
    ),
    PillNavItem(
      icon: Icons.assignment_outlined,
      selectedIcon: Icons.assignment_rounded,
      label: 'Enrollments',
    ),
    PillNavItem(
      icon: Icons.person_outline,
      selectedIcon: Icons.person_rounded,
      label: 'Profile',
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Coming back to the app shows the latest courses and enrollments.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) _refresh(_index);
  }

  void _refresh(int index) {
    if (index == 0) context.read<CatalogProvider>().refresh();
    if (index == 1) context.read<EnrollmentsProvider>().load();
  }

  void _select(int index) {
    setState(() => _index = index);
    _refresh(index);
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ThemeProvider>(); // rebuild the shell when appearance changes
    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        // The Home tab has its own greeting header instead of an app bar.
        appBar: _index == 0
            ? null
            : AppBar(title: Text(context.tr(_titles[_index]))),
        body: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _index,
            children: [
              CoursesTab(
                onOpenProfile: () => setState(() => _index = 2),
                onOpenEnrollments: () => _select(1),
              ),
              MyEnrollmentsTab(onBrowseCourses: () => _select(0)),
              const ProfileTab(),
            ],
          ),
        ),
        bottomNavigationBar: PillNavBar(
          index: _index,
          items: _items,
          onSelected: _select,
        ),
      ),
    );
  }
}
