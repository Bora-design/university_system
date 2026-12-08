import 'package:ums_app/core/api_client.dart';
import 'package:ums_app/models/course_model.dart';
import 'package:ums_app/models/lecturer_model.dart' show DepartmentOption;

class CourseService {
  final _dio = ApiClient.instance.dio;

  Future<List<CourseModel>> fetchAll({String search = ''}) async {
    final response = await _dio.get(
      '/courses',
      queryParameters: search.isEmpty ? null : {'search': search},
    );
    final list = response.data as List;
    return list
        .map((e) => CourseModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<CourseModel>> fetchForLecturer(int lecturerId) async {
    final response = await _dio.get(
      '/lecturer/courses',
      queryParameters: {'lecturer_id': lecturerId},
    );
    final list = response.data as List;
    return list
        .map((e) => CourseModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<DepartmentOption>> fetchDepartments() async {
    final response = await _dio.get('/departments');
    final list = response.data as List;
    return list
        .map((e) => DepartmentOption.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<LecturerOption>> fetchLecturers() async {
    final response = await _dio.get('/lecturers');
    final list = response.data as List;
    return list
        .map((e) => LecturerOption.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // Each method returns the success message from the server.
  Future<String> create({
    required String code,
    required String name,
    int? departmentId,
    int? lecturerId,
  }) async {
    final response = await _dio.post(
      '/courses',
      data: {
        'code': code,
        'name': name,
        'department_id': departmentId,
        'lecturer_id': lecturerId,
      },
    );
    return (response.data as Map)['message'] as String;
  }

  Future<String> update({
    required int id,
    required String code,
    required String name,
    int? departmentId,
    int? lecturerId,
  }) async {
    final response = await _dio.put(
      '/courses/$id',
      data: {
        'code': code,
        'name': name,
        'department_id': departmentId,
        'lecturer_id': lecturerId,
      },
    );
    return (response.data as Map)['message'] as String;
  }

  Future<String> delete(int id) async {
    final response = await _dio.delete('/courses/$id');
    return (response.data as Map)['message'] as String;
  }
}
