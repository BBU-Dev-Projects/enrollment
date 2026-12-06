import 'package:flutter/material.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../models/school_resource.dart';
import '../../services/school_resource_service.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/card_menu_button.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/list_page_view.dart';
import '../../widgets/paginated_list.dart';
import '../../widgets/pagination_controls.dart';
import '../../widgets/user_avatar.dart';
import 'school_resource_form_screen.dart';

class ManageSchoolResourcesScreen extends StatefulWidget {
  final SchoolResourceKind kind;
  const ManageSchoolResourcesScreen({super.key, required this.kind});

  @override
  State<ManageSchoolResourcesScreen> createState() =>
      _ManageSchoolResourcesScreenState();
}

class _ManageSchoolResourcesScreenState
    extends State<ManageSchoolResourcesScreen> {
  final _pagination = PaginationController();
  final _service = SchoolResourceService();
  final _search = TextEditingController();
  List<SchoolResource> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _pagination.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _service.fetch(widget.kind);
      if (mounted) {
        setState(() {
          _items = items;
          _loading = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = context.tr("Could not load {0}.", [
            context.tr(widget.kind.path),
          ]);
          _loading = false;
        });
      }
    }
  }

  Future<void> _edit([SchoolResource? item]) async {
    final result = await Navigator.of(context).push<SchoolResource>(
      MaterialPageRoute(
        builder: (_) =>
            SchoolResourceFormScreen(kind: widget.kind, resource: item),
      ),
    );
    if (result != null && mounted) _load();
  }

  Future<void> _delete(SchoolResource item) async {
    final tr = context.translations.tr;
    final confirmed = await showConfirmationDialog(
      context,
      title: tr("Delete {0}?", [tr(widget.kind.label).toLowerCase()]),
      message: tr("Remove {0}? Remove assigned schedules first.", [item.name]),
      confirmLabel: tr('Delete'),
      destructive: true,
    );

    if (confirmed != true || !mounted) return;
    try {
      await _service.delete(widget.kind, item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(AppToast(tr("{0} deleted.", [tr(widget.kind.label)])));
      _load();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(AppToast(e.message, isError: true));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          AppToast(tr('Could not delete. Please try again.'), isError: true),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final items = _items
        .where(
          (item) => [item.name, item.email, item.location]
              .whereType<String>()
              .any((value) => value.toLowerCase().contains(query)),
        )
        .toList();
    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr(widget.kind.plural))),
      floatingActionButton: FloatingActionButton.extended(
        tooltip: context.tr("New {0}", [
          context.tr(widget.kind.label).toLowerCase(),
        ]),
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
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: context.tr("Search {0}", [
                  context.tr(widget.kind.path),
                ]),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: context.tr('Clear search'),
                        onPressed: () => setState(_search.clear),
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
            const SizedBox(height: 20),
          ],
          emptyState: _error == null && !_loading && items.isEmpty
              ? EmptyState(
                  message: query.isEmpty
                      ? context.tr("No {0} yet", [context.tr(widget.kind.path)])
                      : context.tr('No matches found'),
                  description: query.isEmpty
                      ? context.tr("Create a {0} to get started.", [
                          context.tr(widget.kind.label).toLowerCase(),
                        ])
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
                resetKey: (widget.kind, query),
                controller: _pagination,
                itemBuilder: (context, item) => Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _edit(item),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          widget.kind == SchoolResourceKind.teacher
                              ? UserAvatar(
                                  name: item.name,
                                  url: item.profileImageUrl,
                                  role: 'teacher',
                                  gender: item.gender,
                                  radius: 24,
                                )
                              : Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: AppColors.line),
                                  ),
                                  child: Icon(
                                    Icons.meeting_room_outlined,
                                    size: 22,
                                    color: AppColors.ink,
                                  ),
                                ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                                const SizedBox(height: 3),
                                if (item.capacity != null)
                                  Text(
                                    context.tr("{0} seats{1}", [
                                      item.capacity,
                                      item.location?.isNotEmpty == true
                                          ? ' · ${item.location}'
                                          : '',
                                    ]),
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(color: AppColors.muted),
                                  ),
                                if (item.email?.isNotEmpty == true)
                                  Text(
                                    item.email!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(color: AppColors.muted),
                                  ),
                                if (item.phone?.isNotEmpty == true)
                                  Text(
                                    item.phone!,
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(color: AppColors.muted),
                                  ),
                                const SizedBox(height: 5),
                                Text(
                                  context.tr("{0} schedules{1}", [
                                    item.schedulesCount,
                                    item.isActive
                                        ? ''
                                        : context.tr(' · Inactive'),
                                  ]),
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: AppColors.muted,
                                        fontSize: 12,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          CardMenuButton<String>(
                            tooltip: context.tr('Actions'),
                            onSelected: (value) =>
                                value == 'edit' ? _edit(item) : _delete(item),
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text(context.tr('Edit')),
                              ),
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
