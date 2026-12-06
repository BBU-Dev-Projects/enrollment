class User {
  final int id;
  final String name;
  final String email;
  final String? phone;
  final String? gender; // male | female | null
  final String role; // student | teacher | admin
  final bool isActive;
  final String? profileImageUrl;

  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.isActive = true,
    this.phone,
    this.gender,
    this.profileImageUrl,
  });

  bool get isAdmin => role == 'admin';

  bool get isTeacher => role == 'teacher';

  /// Teachers and admins use the management screens.
  bool get canManageSchool => isTeacher || isAdmin;

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json['id'] as int,
    name: json['name'] as String,
    email: json['email'] as String,
    phone: json['phone'] as String?,
    gender: _gender(json['gender']),
    role: json['role'] == 'staff' ? 'teacher' : json['role'] as String,
    isActive: (json['is_active'] as bool?) ?? true,
    profileImageUrl: json['profile_image_url'] as String?,
  );

  /// Same keys as the API, so fromJson(toJson()) round-trips for local storage.
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'gender': gender,
    'role': role,
    'is_active': isActive,
    'profile_image_url': profileImageUrl,
  };

  static String? _gender(dynamic value) =>
      value == 'male' || value == 'female' ? value as String : null;
}
