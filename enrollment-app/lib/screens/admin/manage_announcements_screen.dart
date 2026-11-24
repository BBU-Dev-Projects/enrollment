import 'package:flutter/material.dart';

import '../../widgets/app_toast.dart';

import '../../widgets/confirmation_dialog.dart';

import '../../widgets/empty_state.dart';
import '../../widgets/list_page_view.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../models/managed_announcement.dart';
import '../../services/announcement_manage_service.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/gradient_scaffold.dart';
import 'announcement_form_screen.dart';

class ManageAnnouncementsScreen extends StatefulWidget {
  const ManageAnnouncementsScreen({super.key});

  @override
  State<ManageAnnouncementsScreen> createState() =>
      _ManageAnnouncementsScreenState();
}

class _ManageAnnouncementsScreenState extends State<ManageAnnouncementsScreen> {
  final _service = AnnouncementManageService();

  List<ManagedAnnouncement> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await _service.fetchAll();
      if (!mounted) return;
      setState(() {
        _items = result;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load announcements.';
        _loading = false;
      });
    }
  }

  Future<void> _openForm([ManagedAnnouncement? item]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AnnouncementFormScreen(item: item)),
    );
    if (saved == true && mounted) _load();
  }

  Future<void> _toggle(ManagedAnnouncement a) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _service.setActive(a.id, !a.isActive);
      messenger.showSnackBar(
        AppToast(
          a.isActive ? 'Announcement hidden.' : 'Announcement is public.',
        ),
      );
      _load();
    } on ApiException catch (e) {
      messenger.showSnackBar(AppToast(e.message, isError: true));
    } catch (_) {
      messenger.showSnackBar(
        AppToast('Something went wrong. Please try again.', isError: true),
      );
    }
  }

  Future<void> _delete(ManagedAnnouncement a) async {
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Delete announcement?',
      message: 'Remove “${a.title}”? This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );

    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await _service.delete(a.id);
      messenger.showSnackBar(AppToast('Announcement deleted.'));
      _load();
    } on ApiException catch (e) {
      messenger.showSnackBar(AppToast(e.message, isError: true));
    } catch (_) {
      messenger.showSnackBar(
        AppToast('Something went wrong. Please try again.', isError: true),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(title: const Text('Announcements')),
      floatingActionButton: FloatingActionButton.extended(
        tooltip: 'New announcement',
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('New'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListPageView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
          emptyState: _error == null && !_loading && _items.isEmpty
              ? const EmptyState(
                  message: 'No announcements yet',
                  description: 'Create an announcement to share an update.',
                )
              : null,
          children: [
            if (_error != null) ...[
              ErrorBanner(_error!),
              TextButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Try again'),
              ),
            ] else if (_loading && _items.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              for (final isPublic in const [true, false]) ...[
                if (_items.any((item) => item.isActive == isPublic)) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        isPublic ? 'Public' : 'Hidden',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  for (final item in _items.where(
                    (item) => item.isActive == isPublic,
                  ))
                    _card(context, item),
                ],
              ],
          ],
        ),
      ),
    );
  }

  Widget _card(BuildContext context, ManagedAnnouncement a) {
    final theme = Theme.of(context);

    return Opacity(
      opacity: a.isActive ? 1 : 0.65,
      child: Card(
        margin: const EdgeInsets.only(bottom: 14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _openForm(a),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _thumb(a),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        a.content,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        a.dateText,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (v) {
                    switch (v) {
                      case 'edit':
                        _openForm(a);
                      case 'toggle':
                        _toggle(a);
                      case 'delete':
                        _delete(a);
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(
                      value: 'toggle',
                      child: Text(a.isActive ? 'Hide' : 'Make public'),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        'Delete',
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
    );
  }

  Widget _thumb(ManagedAnnouncement a) {
    final placeholder = Container(
      width: 72,
      height: 72,
      color: AppColors.surface,
      child: const Icon(
        Icons.campaign_rounded,
        color: AppColors.muted,
        size: 32,
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 72,
        height: 72,
        child: a.imageUrl == null
            ? placeholder
            : Image.network(
                a.imageUrl!,
                fit: BoxFit.cover,
                webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}
