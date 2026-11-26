import '../../widgets/paginated_list.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_exception.dart';
import '../../core/app_localizations.dart';
import '../../models/announcement.dart';
import '../../providers/auth_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../services/announcement_service.dart';
import '../../widgets/announcement_image.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/list_page_view.dart';
import 'announcement_detail_screen.dart';

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  List<Announcement> _items = [];
  String? _error;
  bool _loading = true;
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
      final items = await AnnouncementService().fetch();
      if (!mounted || requestId != _requestId) return;
      final catalog = context.read<CatalogProvider>();
      final studentId = context.read<AuthProvider>().user?.id;
      if (studentId != null) catalog.setStudent(studentId);
      if (!mounted || requestId != _requestId) return;
      catalog.updateAnnouncements(items);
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
            : context.tr('Could not load announcements.');
      });
    }
  }

  @override
  Widget build(BuildContext context) => GradientScaffold(
    appBar: AppBar(
      title: Text(context.tr('Announcements')),
      actions: [
        IconButton(
          tooltip: context.tr('Mark all read'),
          onPressed:
              _loading ||
                  context.watch<CatalogProvider>().unreadAnnouncementsCount == 0
              ? null
              : () =>
                    context.read<CatalogProvider>().markAllAnnouncementsRead(),
          icon: const Icon(Icons.done_all_rounded),
        ),
      ],
    ),
    body: RefreshIndicator(
      onRefresh: _load,
      child: ListPageView(
        emptyState: !_loading && _error == null && _items.isEmpty
            ? EmptyState(
                message: context.tr('No announcements yet'),
                description: context.tr(
                  'School updates will appear here when published.',
                ),
              )
            : null,
        children: [
          if (_error != null) ...[
            ErrorBanner(_error!),
            TextButton(onPressed: _load, child: Text(context.tr('Try again'))),
          ] else if (_loading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            PaginatedList(
              items: _items,
              resetKey: null,
              itemBuilder: (context, announcement) => Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(14),
                  leading: AnnouncementImage(
                    url: announcement.imageUrl,
                    width: 56,
                    height: 56,
                  ),
                  title: Text(
                    announcement.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight:
                          context.watch<CatalogProvider>().isAnnouncementUnread(
                            announcement.id,
                          )
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(
                        announcement.content,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (context.tr(announcement.dateText).isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          context.tr(announcement.dateText),
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (context.watch<CatalogProvider>().isAnnouncementUnread(
                        announcement.id,
                      ))
                        const Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: Badge(smallSize: 7),
                        ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          AnnouncementDetailScreen(announcement: announcement),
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
