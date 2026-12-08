import 'package:dio/dio.dart';
import 'package:ums_app/core/api_client.dart';
import 'package:ums_app/models/course_model.dart';
import 'package:ums_app/models/student_model.dart';
import 'package:ums_app/models/timetable_model.dart';

class StudentService {
  final _dio = ApiClient.instance.dio;

  Future<List<StudentModel>> fetch({String search = ''}) async {
    final response = await _dio.get(
      '/students',
      queryParameters: {'search': search},
    );
    return (response.data as List)
        .map((e) => StudentModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<CourseModel>> fetchCourseCatalog() async {
    final response = await _dio.get('/courses');
    return (response.data as List)
        .map((e) => CourseModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<String> registerForCourse({
    required int studentId,
    required int courseId,
  }) async {
    final response = await _dio.post(
      '/enrollments',
      data: {'student_id': studentId, 'course_id': courseId},
    );
    return response.data['message'] as String;
  }

  Future<List<TimetableModel>> fetchTimetable(int studentId) async {
    final response = await _dio.get(
      '/student/timetable',
      queryParameters: {'student_id': studentId},
    );
    return (response.data as List)
        .map((e) => TimetableModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<StudentProfile> fetchProfile(int studentId) async {
    final response = await _dio.get(
      '/student/profile',
      queryParameters: {'student_id': studentId},
    );
    return StudentProfile.fromJson(response.data as Map<String, dynamic>);
  }

  Future<String> updateProfile({
    required int studentId,
    required String phone,
    required String address,
  }) async {
    final response = await _dio.put(
      '/student/profile',
      data: {'student_id': studentId, 'phone': phone, 'address': address},
    );
    return response.data['message'] as String;
  }

  Future<String> changePassword({
    required int studentId,
    required String currentPassword,
    required String newPassword,
  }) async {
    final response = await _dio.post(
      '/student/change-password',
      data: {
        'student_id': studentId,
        'current_password': currentPassword,
        'new_password': newPassword,
      },
    );
    return response.data['message'] as String;
  }

  Future<String> uploadProfilePicture({
    required int studentId,
    required List<int> bytes,
    required String fileName,
    required String mimeType,
  }) async {
    final response = await _dio.post(
      '/student/profile-picture',
      queryParameters: {'student_id': studentId},
      data: FormData.fromMap({
        'profile_picture': MultipartFile.fromBytes(
          bytes,
          filename: fileName,
          contentType: DioMediaType.parse(mimeType),
        ),
      }),
    );
    return response.data['message'] as String;
  }

  Future<StudentDashboardData> fetchDashboard(int studentId) async {
    final responses = await Future.wait([
      _dio.get('/student/courses', queryParameters: {'student_id': studentId}),
      _dio.get(
        '/student/attendance',
        queryParameters: {'student_id': studentId},
      ),
      _dio.get('/student/grades', queryParameters: {'student_id': studentId}),
    ]);

    final gradesData = responses[2].data as Map<String, dynamic>;

    return StudentDashboardData(
      courses: (responses[0].data as List)
          .map((e) => CourseModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      attendance: (responses[1].data as List)
          .map(
            (e) => StudentAttendanceSummary.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      grades: ((gradesData['courses'] as List?) ?? [])
          .map((e) => StudentGradeSummary.fromJson(e as Map<String, dynamic>))
          .toList(),
      gpa: gradesData['gpa'] == null
          ? null
          : (gradesData['gpa'] as num).toDouble(),
    );
  }

  Future<List<StudentDepartmentOption>> fetchDepartments() async {
    final response = await _dio.get('/departments');
    return (response.data as List)
        .map((e) => StudentDepartmentOption.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // Create, update and delete return the server's message
  Future<String> create(Map<String, dynamic> body) async {
    final response = await _dio.post('/students', data: body);
    return response.data['message'] as String;
  }

  Future<String> update(int id, Map<String, dynamic> body) async {
    final response = await _dio.put('/students/$id', data: body);
    return response.data['message'] as String;
  }

  Future<String> remove(int id) async {
    final response = await _dio.delete('/students/$id');
    return response.data['message'] as String;
  }
}
