import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api_exception.dart';
import '../models/announcement.dart';
import '../models/course.dart';
import '../services/course_service.dart';

class CatalogProvider extends ChangeNotifier {
  final CourseService _service = CourseService();

  List<Course> _courses = [];
  List<Announcement> _announcements = [];
  bool _loadingAnnouncements = false;
  String? _announcementError;
  int? _studentId;
  Set<int> _readAnnouncements = {};
  Future<void>? _readStateLoading;
  int _readStateVersion = 0;
  List<String> _categories = [];
  Map<String, String> _categoryLabels = {};
  String? _category; // null = all
  String _search = '';
  bool _loading = false;
  String? _error;
  int _requestId = 0; // ignores slow, outdated responses
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _requestId++;
    _readStateVersion++;
    super.dispose();
  }

  List<Course> get courses => _courses;
  List<Announcement> get announcements => _announcements;
  bool get isLoadingAnnouncements => _loadingAnnouncements;
  String? get announcementError => _announcementError;
  int get unreadAnnouncementsCount =>
      _announcements.where((item) => isAnnouncementUnread(item.id)).length;
  bool isAnnouncementUnread(int id) => !_readAnnouncements.contains(id);

  Future<void> setStudent(int id) {
    if (_studentId == id) return _readStateLoading ?? Future.value();
    _studentId = id;
    _readAnnouncements = {};
    final version = ++_readStateVersion;
    notifyListeners();
    return _readStateLoading = _loadReadState(id, version);
  }

  Future<void> _loadReadState(int id, int version) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = preferences.getStringList('announcement_reads_$id') ?? [];
      if (_studentId != id || version != _readStateVersion) return;
      _readAnnouncements.addAll(saved.map(int.tryParse).whereType<int>());
      notifyListeners();
    } catch (_) {
      /* Reading still works when local storage is unavailable. */
    }
  }

  void updateAnnouncements(List<Announcement> items) {
    _announcements = items;
    notifyListeners();
  }

  Future<void> markAnnouncementRead(int id) async {
    if (!_readAnnouncements.add(id)) return;
    notifyListeners();
    await _saveReadState();
  }

  Future<void> markAllAnnouncementsRead() async {
    _readAnnouncements.addAll(_announcements.map((item) => item.id));
    notifyListeners();
    await _saveReadState();
  }

  Future<void> _saveReadState() async {
    final studentId = _studentId;
    if (studentId == null) return;
    try {
      final preferences = await SharedPreferences.getInstance();
      if (_studentId != studentId) return;
      await preferences.setStringList(
        'announcement_reads_$studentId',
        _readAnnouncements.map((id) => '$id').toList(),
      );
    } catch (_) {
      /* Keep read state for this session when storage is unavailable. */
    }
  }

  Future<void> refreshAnnouncements() => _loadAnnouncements();
  List<String> get categories => List.unmodifiable(_categories);
  String categoryLabel(String slug) => _categoryLabels[slug] ?? slug;
  String? get category => _category;
  String get search => _search;
  bool get isLoading => _loading;
  String? get error => _error;

  Future<void> refresh() => Future.wait([
    _loadAnnouncements(),
    _loadCourses(refreshCategories: true),
  ]);

  Future<void> setCategory(String? category) {
    _category = category;
    return _loadCourses();
  }

  Future<void> setSearch(String search) {
    if (search == _search) return Future.value();
    _search = search;
    return _loadCourses();
  }

  Future<void> _loadCourses({bool refreshCategories = false}) async {
    final id = ++_requestId;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      List<Course>? allCourses;
      if (refreshCategories) {
        allCourses = await _service.fetchCourses();
        if (id != _requestId) return;
        _categoryLabels = {
          for (final course in allCourses)
            course.category: course.categoryLabel,
        };
        _categories =
            allCourses
                .map((course) => course.category)
                .where((category) => category.isNotEmpty)
                .toSet()
                .toList()
              ..sort();
        if (!_categories.contains(_category)) _category = null;
      }
      final result = allCourses != null && _category == null && _search.isEmpty
          ? allCourses
          : await _service.fetchCourses(category: _category, search: _search);
      if (id != _requestId) return;
      _courses = result;
    } on ApiException catch (e) {
      if (id != _requestId) return;
      _error = e.message;
    } catch (_) {
      if (id != _requestId) return;
      _error = 'Could not load courses.';
    }

    _loading = false;
    notifyListeners();
  }

  /// Announcements are a bonus: if they fail, the course list still works.
  Future<void> _loadAnnouncements() async {
    _loadingAnnouncements = true;
    _announcementError = null;
    notifyListeners();
    try {
      final items = await _service.fetchAnnouncements();
      if (_disposed) return;
      _announcements = items;
    } catch (_) {
      if (_disposed) return;
      _announcementError = 'Announcements are temporarily unavailable.';
    }
    _loadingAnnouncements = false;
    notifyListeners();
  }
}
