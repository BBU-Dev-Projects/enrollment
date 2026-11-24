import '../core/api_client.dart';
import '../models/course_category.dart';

class CategoryService {
  final _api = ApiClient.instance;

  Future<List<CourseCategory>> fetch() async {
    final response = await _api.get('/categories');
    return (response['data'] as List)
        .map((item) => CourseCategory.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<CourseCategory> save(String name, {int? id}) async {
    final response = id == null
        ? await _api.post('/admin/categories', body: {'name': name})
        : await _api.put('/admin/categories/$id', body: {'name': name});
    return CourseCategory.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<void> delete(int id) async {
    await _api.delete('/admin/categories/$id');
  }
}
