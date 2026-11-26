import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_localizations.dart';
import '../models/course_lesson.dart';

/// Icon for a material: document kinds for files, play for video links.
IconData materialIcon(LessonMaterial material) {
  if (!material.isFile) {
    return material.isVideoLink
        ? Icons.play_circle_outline_rounded
        : Icons.link_rounded;
  }
  return switch (material.extension) {
    'pdf' => Icons.picture_as_pdf_outlined,
    'ppt' || 'pptx' => Icons.slideshow_outlined,
    'xls' || 'xlsx' => Icons.table_chart_outlined,
    'zip' => Icons.folder_zip_outlined,
    'jpg' || 'jpeg' || 'png' => Icons.image_outlined,
    'mp4' => Icons.movie_outlined,
    _ => Icons.description_outlined,
  };
}

/// Numbered lessons with their materials. Without [onOpenMaterial] the
/// outline is a locked preview: students see what they will get, not the files.
class CourseOutline extends StatefulWidget {
  final List<CourseLesson> lessons;
  final ValueChanged<LessonMaterial>? onOpenMaterial;

  /// Long outlines start collapsed to this many lessons.
  final int previewCount;

  const CourseOutline({
    super.key,
    required this.lessons,
    this.onOpenMaterial,
    this.previewCount = 6,
  });

  @override
  State<CourseOutline> createState() => _CourseOutlineState();
}

class _CourseOutlineState extends State<CourseOutline> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final lessons = widget.lessons;
    final visible = _showAll || lessons.length <= widget.previewCount
        ? lessons
        : lessons.take(widget.previewCount).toList();

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, lesson) in visible.indexed) ...[
            if (index > 0) const Divider(height: 1),
            _LessonTile(
              number: index + 1,
              lesson: lesson,
              onOpenMaterial: widget.onOpenMaterial,
              initiallyExpanded:
                  widget.onOpenMaterial != null && lessons.length == 1,
            ),
          ],
          if (visible.length < lessons.length) ...[
            const Divider(height: 1),
            TextButton(
              onPressed: () => setState(() => _showAll = true),
              child: Text(context.tr('Show all {0} lessons', [lessons.length])),
            ),
          ],
        ],
      ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  final int number;
  final CourseLesson lesson;
  final ValueChanged<LessonMaterial>? onOpenMaterial;
  final bool initiallyExpanded;

  const _LessonTile({
    required this.number,
    required this.lesson,
    required this.onOpenMaterial,
    required this.initiallyExpanded,
  });

  @override
  Widget build(BuildContext context) {
    final count = lesson.materials.length;
    final hasDetails = lesson.summary != null || count > 0;
    final leading = Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
      ),
      child: Text(
        '$number',
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
      ),
    );
    final title = Text(
      lesson.title,
      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
    );
    final subtitle = count == 0
        ? null
        : Text(
            count == 1
                ? context.tr('1 material')
                : context.tr('{0} materials', [count]),
            style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
          );

    if (!hasDetails) {
      return ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        leading: leading,
        title: title,
      );
    }

    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        tilePadding: const EdgeInsets.symmetric(horizontal: 16),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        leading: leading,
        title: title,
        subtitle: subtitle,
        children: [
          if (lesson.summary != null)
            Padding(
              padding: const EdgeInsets.only(left: 48, bottom: 8),
              child: Text(
                lesson.summary!,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.muted,
                  height: 1.45,
                ),
              ),
            ),
          for (final material in lesson.materials)
            _MaterialRow(material: material, onOpen: onOpenMaterial),
        ],
      ),
    );
  }
}

class _MaterialRow extends StatelessWidget {
  final LessonMaterial material;
  final ValueChanged<LessonMaterial>? onOpen;

  const _MaterialRow({required this.material, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final locked = onOpen == null || !material.isUnlocked;
    return Padding(
      padding: const EdgeInsets.only(left: 40, top: 4),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: locked ? null : () => onOpen!(material),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(materialIcon(material), size: 20, color: AppColors.ink),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        material.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (material.detail.isNotEmpty)
                        Text(
                          material.detail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.muted,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  locked
                      ? Icons.lock_outline_rounded
                      : (material.isFile
                            ? Icons.download_rounded
                            : Icons.open_in_new_rounded),
                  size: 18,
                  color: AppColors.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
