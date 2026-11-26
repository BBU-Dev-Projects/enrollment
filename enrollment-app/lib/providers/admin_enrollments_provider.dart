import 'package:flutter/foundation.dart';

import '../core/api_exception.dart';
import '../models/enrollment.dart';
import '../services/admin_service.dart';

class AdminEnrollmentsProvider extends ChangeNotifier {
  final AdminService _service = AdminService();

  List<Enrollment> _items = [];
  String? _status = 'pending'; // null = all
  String _search = '';
  int _page = 1;
  int _requestedPage = 1;
  int _lastPage = 1;
  bool _loading = false;
  String? _error;
  int _requestId = 0;
  bool _disposed = false;

  List<Enrollment> get items => _items;
  String? get status => _status;
  bool get isLoading => _loading;
  int get page => _page;
  int get requestedPage => _requestedPage;
  int get lastPage => _lastPage;
  String? get error => _error;

  @override
  void dispose() {
    _disposed = true;
    _requestId++;
    super.dispose();
  }

  /// [reset] also clears the filter, so a new login starts clean.
  Future<void> load({bool reset = false, int page = 1}) async {
    final id = ++_requestId;
    if (reset) {
      _items = [];
      _status = 'pending';
      _search = '';
      page = 1;
    }
    _loading = true;
    _requestedPage = page;
    _error = null;
    notifyListeners();

    try {
      final r = await _service.fetchEnrollments(
        status: _status,
        search: _search,
        page: page,
      );
      if (id != _requestId) return;
      if (page > r.lastPage) {
        await load(page: r.lastPage);
        return;
      }
      _items = r.items;
      _page = page;
      _lastPage = r.lastPage;
    } on ApiException catch (e) {
      if (id != _requestId) return;
      _error = e.message;
    } catch (_) {
      if (id != _requestId) return;
      _error = 'Could not load enrollments.';
    }

    _loading = false;
    notifyListeners();
  }

  Future<void> setStatus(String? status) {
    _status = status;
    _items = [];
    _page = 1;
    return load();
  }

  Future<void> setSearch(String search) {
    if (search == _search) return Future.value();
    _search = search;
    _items = [];
    _page = 1;
    return load();
  }

  /// Both return null on success, or an error message to show.
  Future<String?> approve(int id, {String? remarks}) =>
      _act(() => _service.approve(id, remarks: remarks));

  Future<String?> reject(int id, String remarks) =>
      _act(() => _service.reject(id, remarks));

  Future<String?> _act(Future<Enrollment> Function() call) async {
    try {
      final updated = await call();
      if (_disposed) return null;
      final i = _items.indexWhere((e) => e.id == updated.id);
      if (i >= 0) {
        if (_status == null || updated.status == _status) {
          _items[i] = updated;
        } else {
          _items.removeAt(i); // no longer matches the current filter
        }
      }
      await load(page: _page);
      return null;
    } on ApiException catch (e) {
      if (!_disposed && e.statusCode == 409) {
        await load(page: _page);
      }
      return e.message;
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }
}
