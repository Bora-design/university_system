import 'package:ums_app/core/api_client.dart';
import 'package:ums_app/models/user_model.dart';

class AuthService {
  Future<UserModel> login(String username, String password) async {
    final response = await ApiClient.instance.dio.post(
      '/login',
      data: {'username': username, 'password': password},
    );
    return UserModel.fromJson(response.data['user'] as Map<String, dynamic>);
  }
}