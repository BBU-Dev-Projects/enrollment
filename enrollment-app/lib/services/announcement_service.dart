import '../core/api_client.dart';
import '../models/announcement.dart';

class AnnouncementService {
  final _api = ApiClient.instance;

  Future<List<Announcement>> fetch() async {
    final response = await _api.get('/announcements');
    return (response['data'] as List)
        .map((item) => Announcement.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Announcement> fetchOne(int id) async {
    final response = await _api.get('/announcements/$id');
    return Announcement.fromJson(response['data'] as Map<String, dynamic>);
  }
}
