import 'package:flutter/foundation.dart';
import 'package:ums_app/core/api_client.dart';
import 'package:ums_app/models/user_model.dart';
import 'package:ums_app/services/auth_service.dart';

class AuthViewModel extends ChangeNotifier {
  final AuthService _service = AuthService();

  bool _isLoading = false;
  String? _errorMessage;
  UserModel? _user;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  UserModel? get user => _user;

  // Returns true if login worked, false if it failed.
  Future<bool> login(String username, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await _service.login(username.trim(), password);
      ApiClient.instance.dio.options.headers['Authorization'] =
          'Bearer ${_user!.sessionToken}';
      return true;
    } catch (e) {
      _errorMessage = ApiClient.errorMessage(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void logout() {
    ApiClient.instance.dio.options.headers.remove('Authorization');
    _user = null;
    notifyListeners();
  }
}
