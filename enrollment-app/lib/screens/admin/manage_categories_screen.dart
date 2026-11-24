import 'package:flutter/material.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../models/course_category.dart';
import '../../services/category_service.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/list_page_view.dart';
import 'category_form_screen.dart';

class ManageCategoriesScreen extends StatefulWidget {
  const ManageCategoriesScreen({super.key});

  @override
  State<ManageCategoriesScreen> createState() => _ManageCategoriesScreenState();
}

class _ManageCategoriesScreenState extends State<ManageCategoriesScreen> {
  final _service = CategoryService();
  List<CourseCategory> _items = [];
  String _search = '';
  bool _loading = true;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final requestId = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _service.fetch();
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _loading = false;
        _error = error is ApiException
            ? error.message
            : 'Could not load categories.';
      });
    }
  }

  Future<void> _edit([CourseCategory? category]) async {
    final saved = await Navigator.of(context).push<CourseCategory>(
      MaterialPageRoute(builder: (_) => CategoryFormScreen(category: category)),
    );
    if (saved != null && mounted) _load();
  }

  Future<void> _delete(CourseCategory category) async {
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Delete category?',
      message:
          'Remove ${category.name}? Categories with courses must be reassigned first.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    try {
      await _service.delete(category.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(AppToast('Category deleted.'));
      _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppToast(
          error is ApiException ? error.message : 'Could not delete category.',
          isError: true,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items
        .where((item) => item.name.toLowerCase().contains(_search))
        .toList();
    return GradientScaffold(
      appBar: AppBar(title: const Text('Categories')),
      floatingActionButton: FloatingActionButton.extended(
        tooltip: 'New category',
        onPressed: () => _edit(),
        icon: const Icon(Icons.add),
        label: const Text('New'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListPageView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
          header: [
            TextField(
              onChanged: (value) =>
                  setState(() => _search = value.trim().toLowerCase()),
              decoration: const InputDecoration(
                hintText: 'Search categories',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 20),
          ],
          emptyState: !_loading && _error == null && items.isEmpty
              ? EmptyState(
                  message: _search.isEmpty
                      ? 'No categories yet'
                      : 'No matches found',
                  description: _search.isEmpty
                      ? 'Create a category to organize courses.'
                      : 'Try another search.',
                )
              : null,
          children: [
            if (_error != null) ...[
              ErrorBanner(_error!),
              TextButton(onPressed: _load, child: const Text('Try again')),
            ] else if (_loading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              for (final category in items)
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: const Icon(Icons.category_outlined),
                    title: Text(category.name),
                    subtitle: Text(
                      '${category.coursesCount} ${category.coursesCount == 1 ? 'course' : 'courses'}',
                    ),
                    onTap: () => _edit(category),
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) =>
                          value == 'edit' ? _edit(category) : _delete(category),
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 'edit', child: Text('Edit')),
                        if (category.coursesCount == 0)
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text(
                              'Delete',
                              style: TextStyle(color: AppColors.error),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
