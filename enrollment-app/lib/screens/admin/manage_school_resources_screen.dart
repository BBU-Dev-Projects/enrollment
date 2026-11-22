import 'package:flutter/material.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../models/school_resource.dart';
import '../../services/school_resource_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/gradient_scaffold.dart';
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${widget.kind.label.toLowerCase()}?'),
        content: Text(
          'Remove ${item.name}? Assigned schedules must be removed first.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _service.delete(widget.kind, item.id);
      if (mounted) _load();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not delete. Please try again.')),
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
        onPressed: () => _edit(),
        icon: const Icon(Icons.add),
        label: Text('New ${widget.kind.label.toLowerCase()}'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
          children: [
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
            if (_error != null) ...[
              ErrorBanner(_error!),
              TextButton(onPressed: _load, child: const Text('Try again')),
            ] else if (_loading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (items.isEmpty)
              EmptyState(
                message: query.isEmpty
                    ? 'No ${widget.kind.path} yet.'
                    : 'No matches found.',
              )
            else
              for (final item in items)
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    contentPadding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
                    leading: Icon(
                      widget.kind == SchoolResourceKind.teacher
                          ? Icons.person_outline
                          : Icons.meeting_room_outlined,
                    ),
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
                        PopupMenuItem(value: 'delete', child: Text('Delete')),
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
