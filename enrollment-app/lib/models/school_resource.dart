enum SchoolResourceKind {
  teacher('teachers', 'Teacher'),
  room('rooms', 'Room');

  final String path;
  final String label;
  const SchoolResourceKind(this.path, this.label);
  String get plural => '${label}s';
}

/// Shared directory entry used by teacher and room management.
class SchoolResource {
  final int id;
  final String name;
  final String? profileImageUrl;
  final String? email;
  final String? phone;
  final String? gender; // male | female | null
  final String? location;
  final int? capacity;
  final bool isActive;
  final int schedulesCount;

  const SchoolResource({
    required this.id,
    required this.name,
    this.email,
    this.profileImageUrl,
    this.phone,
    this.gender,
    this.location,
    this.capacity,
    this.isActive = true,
    this.schedulesCount = 0,
  });

  factory SchoolResource.fromJson(Map<String, dynamic> json) => SchoolResource(
    id: json['id'] as int,
    name: json['name'] as String,
    email: json['email'] as String?,
    profileImageUrl: json['profile_image_url'] as String?,
    phone: json['phone'] as String?,
    gender: json['gender'] == 'male' || json['gender'] == 'female'
        ? json['gender'] as String
        : null,
    location: json['location'] as String?,
    capacity: (json['capacity'] as num?)?.toInt(),
    isActive: json['is_active'] == true || json['is_active'] == 1,
    schedulesCount: (json['schedules_count'] as num?)?.toInt() ?? 0,
  );
}
