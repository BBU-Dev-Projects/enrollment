import 'package:flutter/material.dart';

import '../../widgets/app_toast.dart';

import '../../widgets/confirmation_dialog.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../models/school_resource.dart';
import '../../services/school_resource_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/list_page_view.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/gradient_scaffold.dart';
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
          _error = 'Could not load ${widget.kind.path}.';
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
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Delete ${widget.kind.label.toLowerCase()}?',
      message: 'Remove ${item.name}? Remove assigned schedules first.',
      confirmLabel: 'Delete',
      destructive: true,
    );

    if (confirmed != true || !mounted) return;
    try {
      await _service.delete(widget.kind, item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(AppToast('${widget.kind.label} deleted.'));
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
          AppToast('Could not delete. Please try again.', isError: true),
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
      appBar: AppBar(title: Text(widget.kind.plural)),
      floatingActionButton: FloatingActionButton.extended(
        tooltip: 'New ${widget.kind.label.toLowerCase()}',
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
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search ${widget.kind.path}',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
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
                      ? 'No ${widget.kind.path} yet'
                      : 'No matches found',
                  description: query.isEmpty
                      ? 'Create a ${widget.kind.label.toLowerCase()} to get started.'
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
              for (final item in items)
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    contentPadding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
                    leading: widget.kind == SchoolResourceKind.teacher
                        ? UserAvatar(
                            name: item.name,
                            url: item.profileImageUrl,
                            radius: 24,
                          )
                        : const Icon(Icons.meeting_room_outlined),
                    title: Text(
                      item.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (item.capacity != null)
                            Text(
                              '${item.capacity} seats${item.location?.isNotEmpty == true ? ' · ${item.location}' : ''}',
                            ),
                          if (item.email?.isNotEmpty == true) Text(item.email!),
                          if (item.phone?.isNotEmpty == true) Text(item.phone!),
                          const SizedBox(height: 4),
                          Text(
                            '${item.schedulesCount} schedules${item.isActive ? '' : ' · Inactive'}',
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    onTap: () => _edit(item),
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) =>
                          value == 'edit' ? _edit(item) : _delete(item),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(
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
