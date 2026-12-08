import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ums_app/core/api_client.dart';
import 'package:ums_app/models/department_model.dart';
import 'package:ums_app/services/department_service.dart';

class DepartmentViewModel extends ChangeNotifier {
  final DepartmentService _service = DepartmentService();

  List<DepartmentModel> departments = [];
  List<HeadOption> heads = [];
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
      departments = await _service.fetchAll(search: _query);
    } catch (e) {
      error = ApiClient.errorMessage(e);
    }
    isLoading = false;
    notifyListeners();
  }

  Future<void> loadHeads() async {
    try {
      heads = await _service.fetchHeads();
      notifyListeners();
    } catch (_) {
      // The form still works without the list (head stays unchanged).
    }
  }

  // Waits 400 ms after the last key press, then searches.
  void setSearch(String value) {
    _query = value.trim();
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), load);
  }

  // Returns true when saved. The text is in [message] either way.
  Future<bool> save({int? id, required String name, int? headId}) async {
    message = null;
    try {
      message = id == null
          ? await _service.create(name: name, headId: headId)
          : await _service.update(id: id, name: name, headId: headId);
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
