import '../../widgets/paginated_list.dart';
import '../../widgets/pagination_controls.dart';
import 'package:flutter/material.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../models/course_category.dart';
import '../../services/category_service.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/card_menu_button.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/list_page_view.dart';
import 'category_form_dialog.dart';

class ManageCategoriesScreen extends StatefulWidget {
  const ManageCategoriesScreen({super.key});

  @override
  State<ManageCategoriesScreen> createState() => _ManageCategoriesScreenState();
}

class _ManageCategoriesScreenState extends State<ManageCategoriesScreen> {
  final _pagination = PaginationController();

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
            : context.tr('Could not load categories.');
      });
    }
  }

  Future<void> _edit([CourseCategory? category]) async {
    final saved = await showCategoryFormDialog(context, category: category);
    if (saved != null && mounted) _load();
  }

  Future<void> _delete(CourseCategory category) async {
    final tr = context.translations.tr;
    final confirmed = await showConfirmationDialog(
      context,
      title: tr('Delete category?'),
      message: tr(
        "Remove {0}? Categories with courses must be reassigned first.",
        [category.name],
      ),
      confirmLabel: tr('Delete'),
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    try {
      await _service.delete(category.id);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(AppToast(tr('Category deleted.')));
      _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppToast(
          error is ApiException
              ? error.message
              : tr('Could not delete category.'),
          isError: true,
        ),
      );
    }
  }

  @override
  void dispose() {
    _pagination.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = _items
        .where((item) => item.name.toLowerCase().contains(_search))
        .toList();
    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('Categories'))),
      floatingActionButton: FloatingActionButton.extended(
        tooltip: context.tr('New category'),
        onPressed: () => _edit(),
        icon: const Icon(Icons.add),
        label: Text(context.tr('New')),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListPageView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
          header: [
            TextField(
              onChanged: (value) =>
                  setState(() => _search = value.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: context.tr('Search categories'),
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 20),
          ],
          emptyState: !_loading && _error == null && items.isEmpty
              ? EmptyState(
                  message: _search.isEmpty
                      ? context.tr('No categories yet')
                      : context.tr('No matches found'),
                  description: _search.isEmpty
                      ? context.tr('Create a category to organize courses.')
                      : context.tr('Try another search.'),
                )
              : null,
          footer: PaginationFooter(controller: _pagination),
          children: [
            if (_error != null) ...[
              ErrorBanner(_error!),
              TextButton(
                onPressed: _load,
                child: Text(context.tr('Try again')),
              ),
            ] else if (_loading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              PaginatedList(
                items: items,
                resetKey: _search,
                controller: _pagination,
                itemBuilder: (context, category) => Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _edit(category),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.line),
                            ),
                            child: Icon(
                              Icons.category_outlined,
                              size: 20,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  category.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${category.coursesCount} ${category.coursesCount == 1 ? context.tr('course') : context.tr('courses')}',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: AppColors.muted),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          CardMenuButton<String>(
                            tooltip: context.tr('Category actions'),
                            onSelected: (value) => value == 'edit'
                                ? _edit(category)
                                : _delete(category),
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text(context.tr('Edit')),
                              ),
                              if (category.coursesCount == 0)
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text(
                                    context.tr('Delete'),
                                    style: TextStyle(color: AppColors.error),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
