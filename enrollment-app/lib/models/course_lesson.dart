/// One lesson in a course outline. Its materials only carry [LessonMaterial.url]
/// or [LessonMaterial.downloadUrl] once the student's enrollment is approved.
class CourseLesson {
  final int id;
  final int position;
  final String title;
  final String? summary;
  final List<LessonMaterial> materials;

  const CourseLesson({
    required this.id,
    required this.position,
    required this.title,
    this.summary,
    this.materials = const [],
  });

  factory CourseLesson.fromJson(Map<String, dynamic> json) => CourseLesson(
    id: json['id'] as int,
    position: (json['position'] as num?)?.toInt() ?? 0,
    title: (json['title'] ?? '') as String,
    summary: (json['summary'] as String?)?.trim().isEmpty == true
        ? null
        : json['summary'] as String?,
    materials: ((json['materials'] as List?) ?? const [])
        .map((e) => LessonMaterial.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

class LessonMaterial {
  final int id;
  final String type; // file | link
  final String title;
  final String? extension;
  final int? size;
  final String? linkHost;
  final String? url;
  final String? downloadUrl;

  const LessonMaterial({
    required this.id,
    required this.type,
    required this.title,
    this.extension,
    this.size,
    this.linkHost,
    this.url,
    this.downloadUrl,
  });

  bool get isFile => type == 'file';

  bool get isVideoLink {
    final host = linkHost ?? '';
    return host.contains('youtu') ||
        host.contains('vimeo') ||
        host.contains('facebook') ||
        host.contains('tiktok');
  }

  /// Where to open it, once unlocked.
  String? get openUrl => isFile ? downloadUrl : url;

  bool get isUnlocked => openUrl != null;

  String get sizeText {
    final bytes = size ?? 0;
    if (bytes <= 0) return '';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).ceil()} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Short label such as "PDF · 1.2 MB" or "youtube.com".
  String get detail => isFile
      ? [
          if (extension?.isNotEmpty == true) extension!.toUpperCase(),
          if (sizeText.isNotEmpty) sizeText,
        ].join(' · ')
      : (linkHost ?? '');

  factory LessonMaterial.fromJson(Map<String, dynamic> json) => LessonMaterial(
    id: json['id'] as int,
    type: (json['type'] ?? 'link') as String,
    title: (json['title'] ?? '') as String,
    extension: json['extension'] as String?,
    size: (json['size'] as num?)?.toInt(),
    linkHost: json['link_host'] as String?,
    url: json['url'] as String?,
    downloadUrl: json['download_url'] as String?,
  );
}
