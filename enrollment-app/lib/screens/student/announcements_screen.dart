import '../../widgets/paginated_list.dart';
import '../../widgets/pagination_controls.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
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
  final _pagination = PaginationController();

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
  void dispose() {
    _pagination.dispose();
    super.dispose();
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
        footer: PaginationFooter(controller: _pagination),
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
              controller: _pagination,
              itemBuilder: (context, announcement) {
                final unread = context
                    .watch<CatalogProvider>()
                    .isAnnouncementUnread(announcement.id);
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => AnnouncementDetailScreen(
                          announcement: announcement,
                        ),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AnnouncementImage(
                            url: announcement.imageUrl,
                            width: 60,
                            height: 60,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        announcement.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 15,
                                          height: 1.3,
                                          fontWeight: unread
                                              ? FontWeight.w700
                                              : FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    if (unread)
                                      Container(
                                        margin: const EdgeInsets.only(
                                          left: 8,
                                          top: 5,
                                        ),
                                        width: 7,
                                        height: 7,
                                        decoration: BoxDecoration(
                                          color: AppColors.ink,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  announcement.content,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: AppColors.muted,
                                        height: 1.4,
                                      ),
                                ),
                                if (context
                                    .tr(announcement.dateText)
                                    .isNotEmpty) ...[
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
                                        context.tr(announcement.dateText),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: AppColors.muted,
                                              fontSize: 11.5,
                                            ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Padding(
                            padding: const EdgeInsets.only(top: 18),
                            child: Icon(
                              Icons.chevron_right_rounded,
                              size: 20,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    ),
  );
}
