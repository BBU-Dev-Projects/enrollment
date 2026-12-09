import '../../widgets/paginated_list.dart';
import '../../widgets/pagination_controls.dart';
import 'package:flutter/material.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../models/managed_announcement.dart';
import '../../services/announcement_manage_service.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/card_menu_button.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/list_page_view.dart';
import 'announcement_form_screen.dart';

class ManageAnnouncementsScreen extends StatefulWidget {
  const ManageAnnouncementsScreen({super.key});

  @override
  State<ManageAnnouncementsScreen> createState() =>
      _ManageAnnouncementsScreenState();
}

class _ManageAnnouncementsScreenState extends State<ManageAnnouncementsScreen> {
  final _pagination = PaginationController();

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
        _error = context.tr('Could not load announcements.');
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
    final tr = context.translations.tr;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _service.setActive(a.id, !a.isActive);
      messenger.showSnackBar(
        AppToast(
          a.isActive
              ? tr('Announcement hidden.')
              : tr('Announcement is public.'),
        ),
      );
      _load();
    } on ApiException catch (e) {
      messenger.showSnackBar(AppToast(e.message, isError: true));
    } catch (_) {
      messenger.showSnackBar(
        AppToast(tr('Something went wrong. Please try again.'), isError: true),
      );
    }
  }

  Future<void> _delete(ManagedAnnouncement a) async {
    final tr = context.translations.tr;
    final confirmed = await showConfirmationDialog(
      context,
      title: tr('Delete announcement?'),
      message: tr("Remove “{0}”? This cannot be undone.", [a.title]),
      confirmLabel: tr('Delete'),
      destructive: true,
    );

    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await _service.delete(a.id);
      messenger.showSnackBar(AppToast(tr('Announcement deleted.')));
      _load();
    } on ApiException catch (e) {
      messenger.showSnackBar(AppToast(e.message, isError: true));
    } catch (_) {
      messenger.showSnackBar(
        AppToast(tr('Something went wrong. Please try again.'), isError: true),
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
    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('Announcements'))),
      floatingActionButton: FloatingActionButton.extended(
        tooltip: context.tr('New announcement'),
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: Text(context.tr('New')),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListPageView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
          emptyState: _error == null && !_loading && _items.isEmpty
              ? EmptyState(
                  message: context.tr('No announcements yet'),
                  description: context.tr(
                    'Create an announcement to share an update.',
                  ),
                )
              : null,
          footer: PaginationFooter(controller: _pagination),
          children: [
            if (_error != null) ...[
              ErrorBanner(_error!),
              TextButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: Text(context.tr('Try again')),
              ),
            ] else if (_loading && _items.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              PaginatedList(
                items: _items,
                controller: _pagination,
                pageBuilder: (context, pageItems) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final isPublic in const [true, false]) ...[
                      if (pageItems.any(
                        (item) => item.isActive == isPublic,
                      )) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 12, bottom: 12),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              isPublic
                                  ? context.tr('Public')
                                  : context.tr('Hidden'),
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        for (final item in pageItems.where(
                          (item) => item.isActive == isPublic,
                        ))
                          _card(context, item),
                      ],
                    ],
                  ],
                ),
              ),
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
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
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
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        a.content,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.muted,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 13,
                            color: AppColors.muted,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            context.tr(a.dateText),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.muted,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                CardMenuButton<String>(
                  tooltip: context.tr('Announcement actions'),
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
                    PopupMenuItem(
                      value: 'edit',
                      child: Text(context.tr('Edit')),
                    ),
                    PopupMenuItem(
                      value: 'toggle',
                      child: Text(
                        a.isActive
                            ? context.tr('Hide')
                            : context.tr('Make public'),
                      ),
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
    );
  }

  Widget _thumb(ManagedAnnouncement a) {
    final placeholder = Container(
      width: 72,
      height: 72,
      color: AppColors.surface,
      child: Icon(Icons.campaign_rounded, color: AppColors.muted, size: 32),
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
