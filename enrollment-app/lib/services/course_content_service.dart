import '../core/api_client.dart';
import '../models/course.dart';
import '../models/course_lesson.dart';

/// Course outline and class materials.
class CourseContentService {
  final ApiClient _api = ApiClient.instance;

  List<CourseLesson> _lessons(Map<String, dynamic> res) => (res['data'] as List)
      .map((e) => CourseLesson.fromJson(e as Map<String, dynamic>))
      .toList();

  // ---- Students (approved enrollment) ----

  Future<List<CourseLesson>> fetchMaterials(int courseId) async =>
      _lessons(await _api.get('/courses/$courseId/materials'));

  // ---- Admin and teachers ----

  Future<List<CourseLesson>> fetchLessons(int courseId) async =>
      _lessons(await _api.get('/admin/courses/$courseId/lessons'));

  Future<Course> saveLearningDetails(
    int courseId, {
    required List<String> outcomes,
    required List<String> includedItems,
    required String? previewVideoUrl,
    required bool hasCertificate,
  }) async {
    final res = await _api.post(
      '/admin/courses/$courseId',
      body: {
        'learning_outcomes': outcomes,
        'included_items': includedItems,
        'preview_video_url': previewVideoUrl,
        'has_certificate': hasCertificate,
      },
    );
    return Course.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<CourseLesson> saveLesson({
    required int courseId,
    int? lessonId,
    required String title,
    required String? summary,
  }) async {
    final body = {'title': title, 'summary': summary};
    final res = lessonId == null
        ? await _api.post('/admin/courses/$courseId/lessons', body: body)
        : await _api.post('/admin/lessons/$lessonId', body: body);
    return CourseLesson.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> deleteLesson(int lessonId) =>
      _api.delete('/admin/lessons/$lessonId');

  Future<List<CourseLesson>> reorder(int courseId, List<int> lessonIds) async =>
      _lessons(
        await _api.post(
          '/admin/courses/$courseId/lessons/order',
          body: {'lesson_ids': lessonIds},
        ),
      );

  Future<LessonMaterial> addLink({
    required int lessonId,
    required String title,
    required String url,
  }) async {
    final res = await _api.post(
      '/admin/lessons/$lessonId/materials',
      body: {'type': 'link', 'title': title, 'url': url},
    );
    return LessonMaterial.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<LessonMaterial> addFile({
    required int lessonId,
    required String title,
    required List<int> bytes,
    required String fileName,
  }) async {
    final res = await _api.postMultipart(
      '/admin/lessons/$lessonId/materials',
      fields: {'type': 'file', 'title': title},
      fileField: 'file',
      fileBytes: bytes,
      fileName: fileName,
    );
    return LessonMaterial.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> deleteMaterial(int materialId) =>
      _api.delete('/admin/materials/$materialId');
}
