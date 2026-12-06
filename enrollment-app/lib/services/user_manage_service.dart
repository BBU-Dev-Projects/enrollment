import 'package:image_picker/image_picker.dart';

import '../core/api_client.dart';
import '../core/constants.dart';
import '../models/user.dart';

class UserManageService {
  final ApiClient _api = ApiClient.instance;

  /// GET /admin/users?role=&search=&page=&per_page=
  Future<({List<User> items, int lastPage, int total})> fetch({
    String? role,
    String? search,
    int page = 1,
  }) async {
    final res = await _api.get(
      '/admin/users',
      query: {
        'role': role,
        'search': search,
        'page': page,
        'per_page': AppConstants.pageSize,
      },
    );

    final items = (res['data'] as List)
        .map((e) => User.fromJson(e as Map<String, dynamic>))
        .toList();
    final meta = (res['meta'] ?? {}) as Map<String, dynamic>;

    return (
      items: items,
      lastPage: (meta['last_page'] ?? 1) as int,
      total: (meta['total'] ?? items.length) as int,
    );
  }

  Future<User> create({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
    required String role,
    String? gender,
    bool isActive = true,
    XFile? image,
  }) => _save('/admin/users', {
    'name': name,
    'email': email,
    'password': password,
    'password_confirmation': passwordConfirmation,
    'role': role,
    'gender': gender,
    'is_active': isActive,
    if (phone.isNotEmpty) 'phone': phone,
  }, image: image);

  /// A non-empty password resets it and signs the user out of other devices.
  Future<User> update({
    required int id,
    required String name,
    required String email,
    required String phone,
    required String role,
    String? gender,
    bool? isActive,
    String? password,
    String? passwordConfirmation,
    String? currentPassword,
    XFile? image,
    bool removeImage = false,
  }) => _save(
    '/admin/users/$id',
    {
      'name': name,
      'email': email,
      'phone': phone,
      'role': role,
      'gender': gender,
      'is_active': ?isActive,
      if (password?.isNotEmpty == true) ...{
        'password': password,
        'password_confirmation': passwordConfirmation,
        if (currentPassword?.isNotEmpty == true)
          'current_password': currentPassword,
      },
    },
    image: image,
    removeImage: removeImage,
  );

  Future<User> _save(
    String path,
    Map<String, dynamic> fields, {
    XFile? image,
    bool removeImage = false,
  }) async {
    final res = image == null && !removeImage
        ? await _api.post(path, body: fields)
        : await _api.postMultipart(
            path,
            fields: {
              for (final entry in fields.entries)
                entry.key: entry.value is bool
                    ? (entry.value as bool ? '1' : '0')
                    : '${entry.value}',
              if (removeImage && image == null) 'remove_image': '1',
            },
            fileField: image == null ? null : 'image',
            fileBytes: image == null ? null : await image.readAsBytes(),
            fileName: image?.name,
          );
    return User.fromJson(res['data'] as Map<String, dynamic>);
  }

  /// DELETE /admin/users/{id}. Throws ApiException with the server's reason,
  /// e.g. "This user has enrollment history and cannot be deleted."
  Future<void> delete(int id) async {
    await _api.delete('/admin/users/$id');
  }
}
