import '../core/api_client.dart';
import '../models/school_resource.dart';

class SchoolResourceService {
  final _api = ApiClient.instance;

  Future<List<SchoolResource>> fetch(SchoolResourceKind kind) async {
    final res = await _api.get('/admin/${kind.path}');
    return (res['data'] as List)
        .map((item) => SchoolResource.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<SchoolResource> save(
    SchoolResourceKind kind,
    Map<String, dynamic> fields, {
    int? id,
  }) async {
    final path = '/admin/${kind.path}';
    final res = id == null
        ? await _api.post(path, body: fields)
        : await _api.put('$path/$id', body: fields);
    return SchoolResource.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> delete(SchoolResourceKind kind, int id) =>
      _api.delete('/admin/${kind.path}/$id');
}
