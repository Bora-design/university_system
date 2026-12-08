import 'package:ums_app/core/api_client.dart';
import 'package:ums_app/models/enrollment_model.dart';

class EnrollmentService {
  Future<List<EnrollmentCourse>> fetchCourses({String search = ''}) async {
    final response = await ApiClient.instance.dio.get(
      '/courses',
      queryParameters: {'search': search},
    );
    return (response.data as List)
        .map((e) => EnrollmentCourse.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<EnrollmentStudent>> fetchStudents() async {
    final response = await ApiClient.instance.dio.get('/students');
    return (response.data as List)
        .map((e) => EnrollmentStudent.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<EnrollmentModel>> fetchEnrollments(int courseId) async {
    final response = await ApiClient.instance.dio.get(
      '/enrollments',
      queryParameters: {'course_id': courseId},
    );
    return (response.data as List)
        .map((e) => EnrollmentModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // Returns the server's message, for example "Student enrolled"
  Future<String> enroll(int studentId, int courseId) async {
    final response = await ApiClient.instance.dio.post(
      '/enrollments',
      data: {'student_id': studentId, 'course_id': courseId},
    );
    return response.data['message'] as String;
  }

  Future<String> remove(int enrollmentId) async {
    final response =
        await ApiClient.instance.dio.delete('/enrollments/$enrollmentId');
    return response.data['message'] as String;
  }
}