import 'package:ums_app/core/api_client.dart';
import 'package:ums_app/models/department_model.dart';

class DepartmentService {
  final _dio = ApiClient.instance.dio;

  Future<List<DepartmentModel>> fetchAll({String search = ''}) async {
    final response = await _dio.get(
      '/departments',
      queryParameters: search.isEmpty ? null : {'search': search},
    );
    final list = response.data as List;
    return list
        .map((e) => DepartmentModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<HeadOption>> fetchHeads() async {
    final response = await _dio.get('/heads');
    final list = response.data as List;
    return list
        .map((e) => HeadOption.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // Each method returns the success message from the server.
  Future<String> create({required String name, int? headId}) async {
    final response = await _dio.post(
      '/departments',
      data: {'name': name, 'head_id': headId},
    );
    return (response.data as Map)['message'] as String;
  }

  Future<String> update({
    required int id,
    required String name,
    int? headId,
  }) async {
    final response = await _dio.put(
      '/departments/$id',
      data: {'name': name, 'head_id': headId},
    );
    return (response.data as Map)['message'] as String;
  }

  Future<String> delete(int id) async {
    final response = await _dio.delete('/departments/$id');
    return (response.data as Map)['message'] as String;
  }
}
