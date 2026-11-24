class CourseCategory {
  final int id;
  final String name;
  final String slug;
  final int coursesCount;

  const CourseCategory({
    required this.id,
    required this.name,
    required this.slug,
    this.coursesCount = 0,
  });

  factory CourseCategory.fromJson(Map<String, dynamic> json) => CourseCategory(
    id: json['id'] as int,
    name: json['name'] as String,
    slug: json['slug'] as String,
    coursesCount: (json['courses_count'] as num?)?.toInt() ?? 0,
  );
}
