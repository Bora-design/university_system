import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ums_app/core/api_client.dart';
import 'package:ums_app/models/course_model.dart';
import 'package:ums_app/models/lecturer_model.dart' show DepartmentOption;
import 'package:ums_app/services/course_service.dart';

class CourseViewModel extends ChangeNotifier {
  final CourseService _service = CourseService();

  List<CourseModel> courses = [];
  List<DepartmentOption> departments = [];
  List<LecturerOption> lecturers = [];
  bool isLoading = false;
  String? error; // problem while loading the list
  String? message; // result of the last save or delete

  String _query = '';
  Timer? _debounce;
  bool _disposed = false;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      courses = await _service.fetchAll(search: _query);
    } catch (e) {
      error = ApiClient.errorMessage(e);
    }
    isLoading = false;
    notifyListeners();
  }

  // Lists for the two dropdowns in the form.
  Future<void> loadOptions() async {
    try {
      departments = await _service.fetchDepartments();
      lecturers = await _service.fetchLecturers();
      notifyListeners();
    } catch (_) {
      // The form still works without the lists (values stay unchanged).
    }
  }

  // Waits 400 ms after the last key press, then searches.
  void setSearch(String value) {
    _query = value.trim();
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), load);
  }

  // Returns true when saved. The text is in [message] either way.
  Future<bool> save({
    int? id,
    required String code,
    required String name,
    int? departmentId,
    int? lecturerId,
  }) async {
    message = null;
    try {
      message = id == null
          ? await _service.create(
              code: code,
              name: name,
              departmentId: departmentId,
              lecturerId: lecturerId,
            )
          : await _service.update(
              id: id,
              code: code,
              name: name,
              departmentId: departmentId,
              lecturerId: lecturerId,
            );
      await load();
      return true;
    } catch (e) {
      message = ApiClient.errorMessage(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> remove(int id) async {
    message = null;
    try {
      message = await _service.delete(id);
      await load();
      return true;
    } catch (e) {
      message = ApiClient.errorMessage(e);
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    super.dispose();
  }
}
