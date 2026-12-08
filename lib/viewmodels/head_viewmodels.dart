import 'package:flutter/foundation.dart';
import 'package:ums_app/core/api_client.dart';
import 'package:ums_app/models/head_models.dart';
import 'package:ums_app/services/head_service.dart';

// Base class for the read-only lists (courses, lecturers, students, timetable)
abstract class HeadListViewModel<T> extends ChangeNotifier {
  final int departmentId;
  final HeadService service = HeadService();

  HeadListViewModel(this.departmentId);

  List<T> _all = [];
  bool _isLoading = false;
  String? _error;
  String _query = '';
  bool _disposed = false;

  bool get isLoading => _isLoading;
  String? get error => _error;

  // The items that match the search (and any extra filter)
  List<T> get items {
    final q = _query.toLowerCase();
    return _all.where((item) => matches(item, q)).toList();
  }

  Future<List<T>> fetch();
  bool matches(T item, String query);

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
      _all = await fetch();
    } catch (e) {
      _error = ApiClient.errorMessage(e);
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  void setQuery(String text) {
    _query = text.trim();
    _notify();
  }
}

class HeadCoursesViewModel extends HeadListViewModel<HeadCourse> {
  HeadCoursesViewModel(super.departmentId);

  @override
  Future<List<HeadCourse>> fetch() => service.fetchCourses(departmentId);

  @override
  bool matches(HeadCourse c, String q) =>
      q.isEmpty ||
      c.code.toLowerCase().contains(q) ||
      c.name.toLowerCase().contains(q) ||
      (c.lecturerName ?? '').toLowerCase().contains(q);
}

class HeadLecturersViewModel extends HeadListViewModel<HeadPerson> {
  HeadLecturersViewModel(super.departmentId);

  @override
  Future<List<HeadPerson>> fetch() =>
      service.fetchPeople('/lecturers', departmentId);

  @override
  bool matches(HeadPerson p, String q) =>
      q.isEmpty ||
      p.name.toLowerCase().contains(q) ||
      p.username.toLowerCase().contains(q);
}

class HeadStudentsViewModel extends HeadListViewModel<HeadPerson> {
  HeadStudentsViewModel(super.departmentId);

  @override
  Future<List<HeadPerson>> fetch() =>
      service.fetchPeople('/students', departmentId);

  @override
  bool matches(HeadPerson p, String q) =>
      q.isEmpty ||
      p.name.toLowerCase().contains(q) ||
      p.username.toLowerCase().contains(q);
}

class HeadTimetableViewModel extends HeadListViewModel<HeadClassEntry> {
  HeadTimetableViewModel(super.departmentId);

  // null = all days, otherwise 'Monday', 'Tuesday', ...
  String? _day;
  String? get day => _day;

  void setDay(String? value) {
    _day = value;
    _notify();
  }

  @override
  Future<List<HeadClassEntry>> fetch() => service.fetchTimetable(departmentId);

  @override
  bool matches(HeadClassEntry c, String q) {
    if (_day != null && c.day != _day) return false;
    return q.isEmpty ||
        c.courseCode.toLowerCase().contains(q) ||
        c.courseName.toLowerCase().contains(q) ||
        (c.lecturerName ?? '').toLowerCase().contains(q) ||
        (c.room ?? '').toLowerCase().contains(q);
  }
}

class HeadProfileViewModel extends ChangeNotifier {
  final HeadService _service = HeadService();
  final int departmentId;
  bool _disposed = false;

  HeadProfileViewModel(this.departmentId);

  HeadDepartment? _department;
  bool _isLoading = false;
  String? _error;

  HeadDepartment? get department => _department;
  bool get isLoading => _isLoading;
  String? get error => _error;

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
      _department = await _service.fetchDepartment(departmentId);
    } catch (e) {
      _error = ApiClient.errorMessage(e);
    } finally {
      _isLoading = false;
      _notify();
    }
  }
}