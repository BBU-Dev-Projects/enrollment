import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api_exception.dart';
import '../../core/app_colors.dart';
import '../../core/app_localizations.dart';
import '../../models/course.dart';
import '../../models/course_lesson.dart';
import '../../services/course_content_service.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/course_outline.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/gradient_scaffold.dart';
import '../../widgets/list_page_view.dart';

/// Lessons with their files and links, for students whose enrollment is approved.
class CourseMaterialsScreen extends StatefulWidget {
  final Course course;

  const CourseMaterialsScreen({super.key, required this.course});

  @override
  State<CourseMaterialsScreen> createState() => _CourseMaterialsScreenState();
}

class _CourseMaterialsScreenState extends State<CourseMaterialsScreen> {
  /// Download links are signed for 30 minutes; refresh a little before that.
  static const _linkLifetime = Duration(minutes: 25);

  final _service = CourseContentService();
  List<CourseLesson>? _lessons;
  DateTime? _loadedAt;
  String? _error;
  bool _loading = true;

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
      final lessons = await _service.fetchMaterials(widget.course.id);
      if (!mounted) return;
      setState(() {
        _lessons = lessons;
        _loadedAt = DateTime.now();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is ApiException
            ? e.message
            : context.tr('Something went wrong. Please try again.');
        _loading = false;
      });
    }
  }

  Future<void> _open(LessonMaterial material) async {
    final tr = context.translations.tr;
    final messenger = ScaffoldMessenger.of(context);
    var target = material;
    if (_loadedAt == null ||
        DateTime.now().difference(_loadedAt!) > _linkLifetime) {
      await _load();
      final fresh = _lessons
          ?.expand((lesson) => lesson.materials)
          .where((m) => m.id == material.id)
          .firstOrNull;
      if (fresh == null) return;
      target = fresh;
    }
    final uri = Uri.tryParse(target.openUrl ?? '');
    final opened =
        uri != null &&
        await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened) {
      messenger.showSnackBar(
        AppToast(tr('Could not open this material.'), isError: true),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lessons = _lessons ?? const <CourseLesson>[];
    final materials = lessons.fold<int>(
      0,
      (sum, lesson) => sum + lesson.materials.length,
    );

    return GradientScaffold(
      appBar: AppBar(title: Text(context.tr('Class materials'))),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListPageView(
          header: [
            Text(
              widget.course.title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (_lessons != null) ...[
              const SizedBox(height: 4),
              Text(
                [
                  lessons.length == 1
                      ? context.tr('1 lesson')
                      : context.tr('{0} lessons', [lessons.length]),
                  materials == 1
                      ? context.tr('1 material')
                      : context.tr('{0} materials', [materials]),
                ].join(' · '),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                ),
              ),
            ],
            const SizedBox(height: 16),
          ],
          emptyState: !_loading && _error == null && lessons.isEmpty
              ? EmptyState(
                  message: context.tr('No materials yet'),
                  description: context.tr(
                    'Your teacher will add lessons and files here.',
                  ),
                )
              : null,
          children: [
            if (_loading && _lessons == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null) ...[
              ErrorBanner(_error!),
              TextButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: Text(context.tr('Try again')),
              ),
            ] else if (lessons.isNotEmpty)
              CourseOutline(
                lessons: lessons,
                onOpenMaterial: _open,
                previewCount: 1000,
              ),
          ],
        ),
      ),
    );
  }
}
