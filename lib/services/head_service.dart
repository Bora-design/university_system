import 'package:ums_app/core/api_client.dart';
import 'package:ums_app/models/head_models.dart';

// Read-only calls for the Department Head.
// Every list is filtered to the head's own department.
class HeadService {
  Future<List<Map<String, dynamic>>> _getList(String path) async {
    final response = await ApiClient.instance.dio.get(path);
    return (response.data as List).map((e) => e as Map<String, dynamic>).toList();
  }

  Future<List<HeadCourse>> fetchCourses(int departmentId) async {
    final rows = await _getList('/courses');
    return rows
        .where((e) => e['department_id'] == departmentId)
        .map(HeadCourse.fromJson)
        .toList();
  }

  // path is '/lecturers' or '/students'
  Future<List<HeadPerson>> fetchPeople(String path, int departmentId) async {
    final rows = await _getList(path);
    return rows
        .where((e) => e['department_id'] == departmentId)
        .map(HeadPerson.fromJson)
        .toList();
  }

  Future<List<HeadClassEntry>> fetchTimetable(int departmentId) async {
    final courses = await _getList('/courses');
    final ids = courses
        .where((e) => e['department_id'] == departmentId)
        .map((e) => e['id'])
        .toSet();

    final rows = await _getList('/timetable');
    return rows
        .where((e) => ids.contains(e['course_id']))
        .map(HeadClassEntry.fromJson)
        .toList();
  }

  Future<HeadDepartment?> fetchDepartment(int departmentId) async {
    final rows = await _getList('/departments');
    for (final row in rows) {
      if (row['id'] == departmentId) return HeadDepartment.fromJson(row);
    }
    return null;
  }
}