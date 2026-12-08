import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ums_app/core/api_client.dart';
import 'package:ums_app/models/enrollment_model.dart';
import 'package:ums_app/services/enrollment_service.dart';

class EnrollmentViewModel extends ChangeNotifier {
  final EnrollmentService _service = EnrollmentService();
  Timer? _debounce;
  bool _disposed = false;
  String _search = '';

  // Course list (left side)
  List<EnrollmentCourse> _courses = [];
  bool _isLoadingCourses = false;
  String? _coursesError;

  // Selected course and its students (right side)
  EnrollmentCourse? _selectedCourse;
  List<EnrollmentModel> _enrollments = [];
  bool _isLoadingEnrollments = false;
  String? _enrollmentsError;

  // All students, used by the "Add student" pop-up
  List<EnrollmentStudent> _allStudents = [];
  bool _isLoadingStudents = false;
  String? _studentsError;

  // True while adding or removing a student
  bool _isBusy = false;
  // Text of the last add/remove result (success or error)
  String? _message;

  List<EnrollmentCourse> get courses => _courses;
  bool get isLoadingCourses => _isLoadingCourses;
  String? get coursesError => _coursesError;

  EnrollmentCourse? get selectedCourse => _selectedCourse;
  List<EnrollmentModel> get enrollments => _enrollments;
  bool get isLoadingEnrollments => _isLoadingEnrollments;
  String? get enrollmentsError => _enrollmentsError;

  bool get isLoadingStudents => _isLoadingStudents;
  String? get studentsError => _studentsError;

  bool get isBusy => _isBusy;
  String? get message => _message;

  // Students that are not enrolled in the selected course yet
  List<EnrollmentStudent> get availableStudents {
    final enrolledIds = _enrollments.map((e) => e.studentId).toSet();
    return _allStudents.where((s) => !enrolledIds.contains(s.id)).toList();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> loadCourses() async {
    _isLoadingCourses = true;
    _coursesError = null;
    _notify();

    try {
      _courses = await _service.fetchCourses(search: _search);
    } catch (e) {
      _coursesError = ApiClient.errorMessage(e);
    } finally {
      _isLoadingCourses = false;
      _notify();
    }
  }

  // Waits 400 ms after the last key press before searching
  void setSearch(String text) {
    _search = text.trim();
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), loadCourses);
  }

  Future<void> selectCourse(EnrollmentCourse course) async {
    _selectedCourse = course;
    _enrollments = [];
    _enrollmentsError = null;
    _message = null;
    _notify();
    await loadEnrollments();
  }

  // quiet = true refreshes the list without showing the big spinner
  Future<void> loadEnrollments({bool quiet = false}) async {
    final course = _selectedCourse;
    if (course == null) return;

    _isLoadingEnrollments = !quiet;
    _enrollmentsError = null;
    _notify();

    try {
      final list = await _service.fetchEnrollments(course.id);
      if (_selectedCourse?.id == course.id) _enrollments = list;
    } catch (e) {
      if (_selectedCourse?.id == course.id) {
        _enrollmentsError = ApiClient.errorMessage(e);
      }
    } finally {
      _isLoadingEnrollments = false;
      _notify();
    }
  }

  Future<void> loadStudents() async {
    _isLoadingStudents = true;
    _studentsError = null;
    _notify();

    try {
      _allStudents = await _service.fetchStudents();
    } catch (e) {
      _studentsError = ApiClient.errorMessage(e);
    } finally {
      _isLoadingStudents = false;
      _notify();
    }
  }

  // Returns true if the student was enrolled. The text goes into [message].
  Future<bool> enroll(int studentId) async {
    final course = _selectedCourse;
    if (course == null) return false;

    _isBusy = true;
    _message = null;
    _notify();

    try {
      _message = await _service.enroll(studentId, course.id);
      await loadEnrollments(quiet: true);
      return true;
    } catch (e) {
      _message = ApiClient.errorMessage(e);
      return false;
    } finally {
      _isBusy = false;
      _notify();
    }
  }

  // Returns true if the student was removed. The text goes into [message].
  Future<bool> remove(EnrollmentModel enrollment) async {
    _isBusy = true;
    _message = null;
    _notify();

    try {
      _message = await _service.remove(enrollment.id);
      await loadEnrollments(quiet: true);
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