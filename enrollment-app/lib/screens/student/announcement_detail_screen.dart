import 'dart:typed_data';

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
import '../../widgets/error_banner.dart';
import '../../widgets/gradient_scaffold.dart';

class AnnouncementDetailScreen extends StatefulWidget {
  final Announcement announcement;
  final bool preview;
  final Uint8List? previewImage;

  const AnnouncementDetailScreen({
    super.key,
    required this.announcement,
    this.preview = false,
    this.previewImage,
  });

  @override
  State<AnnouncementDetailScreen> createState() =>
      _AnnouncementDetailScreenState();
}

class _AnnouncementDetailScreenState extends State<AnnouncementDetailScreen> {
  late Future<Announcement> _future;

  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  Future<Announcement> _fetch() async {
    if (widget.preview) return widget.announcement;
    final announcement = await AnnouncementService().fetchOne(
      widget.announcement.id,
    );
    if (mounted) {
      final catalog = context.read<CatalogProvider>();
      final studentId = context.read<AuthProvider>().user?.id;
      if (studentId != null) {
        catalog.setStudent(studentId);
        if (mounted && context.read<AuthProvider>().user?.id == studentId) {
          catalog.markAnnouncementRead(announcement.id);
        }
      }
    }
    return announcement;
  }

  @override
  Widget build(BuildContext context) => GradientScaffold(
    appBar: AppBar(
      title: Text(
        widget.preview
            ? context.tr('Announcement preview')
            : context.tr('Announcement'),
      ),
    ),
    body: FutureBuilder<Announcement>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          final error = snapshot.error;
          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                ErrorBanner(
                  error is ApiException && error.statusCode == 404
                      ? context.tr('This announcement is no longer public.')
                      : error is ApiException
                      ? error.message
                      : context.tr('Could not load announcement.'),
                ),
                TextButton(
                  onPressed: () => setState(() => _future = _fetch()),
                  child: Text(context.tr('Try again')),
                ),
              ],
            ),
          );
        }
        return _article(context, snapshot.data!);
      },
    ),
  );

  Widget _article(BuildContext context, Announcement announcement) {
    final theme = Theme.of(context);
    final date = DateTime.tryParse(announcement.createdAt ?? '');
    final dateLabel = date == null
        ? announcement.dateText
        : MaterialLocalizations.of(context).formatShortDate(date);
    final hasImage =
        announcement.imageUrl != null || widget.previewImage != null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.preview) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.visibility_outlined, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            context.tr(
                              'Preview only · This does not publish your changes.',
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                Text(
                  announcement.title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontSize: 26,
                    height: 1.4,
                    letterSpacing: 0,
                  ),
                ),
                if (dateLabel.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 15,
                        color: AppColors.muted,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          dateLabel,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 20),
                if (hasImage)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: ColoredBox(
                      color: AppColors.surface,
                      child: LayoutBuilder(
                        builder: (context, constraints) => AnnouncementImage(
                          url: announcement.imageUrl,
                          bytes: widget.previewImage,
                          width: double.infinity,
                          height: constraints.maxWidth * 0.75,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  )
                else
                  const Divider(),
                const SizedBox(height: 24),
                SelectableText(
                  announcement.content,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontSize: 16,
                    height: 1.75,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
