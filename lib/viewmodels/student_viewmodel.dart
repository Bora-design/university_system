import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ums_app/core/api_client.dart';
import 'package:ums_app/models/student_model.dart';
import 'package:ums_app/services/student_service.dart';

class StudentViewModel extends ChangeNotifier {
  final StudentService _service = StudentService();
  Timer? _debounce;
  bool _disposed = false;
  String _search = '';

  List<StudentModel> _students = [];
  bool _isLoading = false;
  String? _error;

  List<StudentDepartmentOption> _departments = [];

  // True while saving or deleting
  bool _isBusy = false;
  // Text of the last save/delete result (success or error)
  String? _message;

  List<StudentModel> get students => _students;
  bool get isLoading => _isLoading;
  String? get error => _error;
  List<StudentDepartmentOption> get departments => _departments;
  bool get isBusy => _isBusy;
  String? get message => _message;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    _notify();

    try {
      _students = await _service.fetch(search: _search);
    } catch (e) {
      _error = ApiClient.errorMessage(e);
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  // Waits 400 ms after the last key press before searching
  void setSearch(String text) {
    _search = text.trim();
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), load);
  }

  Future<void> loadDepartments() async {
    try {
      _departments = await _service.fetchDepartments();
      _notify();
    } catch (e) {
      _message = ApiClient.errorMessage(e);
      _notify();
    }
  }

  // id = null creates a new student, otherwise it edits that student.
  // password can stay empty when editing (the old password is kept).
  // Returns true on success. The server's text goes into [message].
  Future<bool> save({
    int? id,
    required String name,
    required String username,
    String? email,
    String? password,
    int? departmentId,
  }) async {
    _isBusy = true;
    _message = null;
    _notify();

    final body = <String, dynamic>{
      'name': name.trim(),
      'username': username.trim(),
      'email': email?.trim(),
      'department_id': departmentId,
    };
    if (password != null && password.isNotEmpty) {
      body['password'] = password;
    }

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
