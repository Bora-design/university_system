import 'package:flutter/foundation.dart';
import 'package:ums_app/core/api_client.dart';
import 'package:ums_app/models/dashboard_model.dart';
import 'package:ums_app/services/dashboard_service.dart';

class DashboardViewModel extends ChangeNotifier {
  final DashboardService _service = DashboardService();

  bool _isLoading = false;
  String? _errorMessage;
  DashboardModel? _data;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  DashboardModel? get data => _data;

  Future<void> load({int? departmentId}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _data = await _service.fetch(departmentId: departmentId);
    } catch (e) {
      _errorMessage = ApiClient.errorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}