import 'package:ums_app/core/api_client.dart';
import 'package:ums_app/models/lecturer_model.dart';

class LecturerService {
  final _dio = ApiClient.instance.dio;

  Future<List<LecturerModel>> fetchAll({String search = ''}) async {
    final response = await _dio.get(
      '/lecturers',
      queryParameters: search.isEmpty ? null : {'search': search},
    );
    final list = response.data as List;
    return list
        .map((e) => LecturerModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<DepartmentOption>> fetchDepartments() async {
    final response = await _dio.get('/departments');
    final list = response.data as List;
    return list
        .map((e) => DepartmentOption.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // Each method returns the success message from the server.
  Future<String> create({
    required String name,
    required String username,
    required String password,
    int? departmentId,
  }) async {
    final response = await _dio.post(
      '/lecturers',
      data: {
        'name': name,
        'username': username,
        'password': password,
        'department_id': departmentId,
      },
    );
    return (response.data as Map)['message'] as String;
  }

  // password == null (or empty) keeps the old password.
  Future<String> update({
    required int id,
    required String name,
    required String username,
    String? password,
    int? departmentId,
  }) async {
    final body = <String, dynamic>{
      'name': name,
      'username': username,
      'department_id': departmentId,
    };
    if (password != null && password.isNotEmpty) {
      body['password'] = password;
    }
    final response = await _dio.put('/lecturers/$id', data: body);
    return (response.data as Map)['message'] as String;
  }

  Future<String> delete(int id) async {
    final response = await _dio.delete('/lecturers/$id');
    return (response.data as Map)['message'] as String;
  }
}
