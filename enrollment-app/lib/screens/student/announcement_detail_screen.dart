import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/auth_provider.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../models/announcement.dart';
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
      title: Text(widget.preview ? 'Announcement preview' : 'Announcement'),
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
                      ? 'This announcement is no longer public.'
                      : error is ApiException
                      ? error.message
                      : 'Could not load announcement.',
                ),
                TextButton(
                  onPressed: () => setState(() => _future = _fetch()),
                  child: const Text('Try again'),
                ),
              ],
            ),
          );
        }
        final announcement = snapshot.data!;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            if (widget.preview) ...[
              const Text(
                'Preview only · This does not publish your changes.',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 16),
            ],
            if (announcement.imageUrl != null ||
                widget.previewImage != null) ...[
              AnnouncementImage(
                url: announcement.imageUrl,
                bytes: widget.previewImage,
                width: double.infinity,
                height: 240,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 20),
            ],
            Text(
              announcement.title,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            if (announcement.dateText.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                announcement.dateText,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.muted),
              ),
            ],
            const SizedBox(height: 20),
            SelectableText(
              announcement.content,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(height: 1.6),
            ),
          ],
        );
      },
    ),
  );
}
