import 'package:flutter/foundation.dart';
import 'package:ums_app/core/api_client.dart';
import 'package:ums_app/models/timetable_model.dart';
import 'package:ums_app/services/timetable_service.dart';

class TimetableViewModel extends ChangeNotifier {
  final TimetableService _service = TimetableService();
  bool _disposed = false;

  List<TimetableModel> _items = [];
  bool _isLoading = false;
  String? _error;

  // null = all days, otherwise 'Monday', 'Tuesday', ...
  String? _day;

  List<TimetableCourseOption> _courses = [];

  bool _isBusy = false;
  String? _message;

  List<TimetableModel> get items => _items;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get day => _day;
  List<TimetableCourseOption> get courses => _courses;
  bool get isBusy => _isBusy;
  String? get message => _message;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    _notify();

    try {
      _items = await _service.fetch(day: _day);
    } catch (e) {
      _error = ApiClient.errorMessage(e);
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  void setDay(String? day) {
    _day = day;
    load();
  }

  Future<void> loadCourses() async {
    try {
      _courses = await _service.fetchCourses();
      _notify();
    } catch (e) {
      _message = ApiClient.errorMessage(e);
      _notify();
    }
  }

  // id = null creates a new class, otherwise it edits that class.
  // Returns true on success. The server's text goes into [message].
  Future<bool> save({
    int? id,
    required int courseId,
    required String day,
    required String startTime,
    required String endTime,
    String? room,
  }) async {
    _isBusy = true;
    _message = null;
    _notify();

    final body = {
      'course_id': courseId,
      'day': day,
      'start_time': startTime,
      'end_time': endTime,
      'room': (room == null || room.trim().isEmpty) ? null : room.trim(),
    };

    try {
      _message = id == null
          ? await _service.create(body)
          : await _service.update(id, body);
      await load();
      return true;
    } catch (e) {
      _message = ApiClient.errorMessage(e);
      return false;
    } finally {
      _isBusy = false;
      _notify();
    }
  }

  Future<bool> remove(int id) async {
    _isBusy = true;
    _message = null;
    _notify();

    try {
      _message = await _service.remove(id);
      await load();
      return true;
    } catch (e) {
      _message = ApiClient.errorMessage(e);
      return false;
    } finally {
      _isBusy = false;
      _notify();
    }
  }
}