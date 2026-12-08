import 'package:ums_app/core/api_client.dart';

class AttendanceService {
  Future<void> markPresent({
    required int courseId,
    required int studentId,
    required String date,
  }) async {
    await ApiClient.instance.dio.post(
      '/attendance',
      data: {
        'course_id': courseId,
        'date': date,
        'records': [
          {'student_id': studentId, 'status': 'present'},
        ],
      },
    );
  }
}
