import 'package:image_picker/image_picker.dart';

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
    XFile? image,
    bool removeImage = false,
  }) async {
    final path = '/admin/${kind.path}';
    if (kind == SchoolResourceKind.teacher && (image != null || removeImage)) {
      final res = await _api.postMultipart(
        id == null ? path : '$path/$id',
        fields: {
          for (final entry in fields.entries)
            entry.key: entry.value == null
                ? ''
                : entry.value is bool
                ? (entry.value == true ? '1' : '0')
                : '${entry.value}',
          if (removeImage && image == null) 'remove_image': '1',
        },
        fileField: image == null ? null : 'image',
        fileBytes: image == null ? null : await image.readAsBytes(),
        fileName: image?.name,
      );
      return SchoolResource.fromJson(res['data'] as Map<String, dynamic>);
    }
    final res = id == null
        ? await _api.post(path, body: fields)
        : await _api.put('$path/$id', body: fields);
    return SchoolResource.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<void> delete(SchoolResourceKind kind, int id) =>
      _api.delete('/admin/${kind.path}/$id');
}
