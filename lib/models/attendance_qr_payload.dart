import 'dart:convert';

class AttendanceQrPayload {
  static const _type = 'ums_attendance';

  final int courseId;
  final String date;

  const AttendanceQrPayload({required this.courseId, required this.date});

  String toQrData() => jsonEncode({
    'type': _type,
    'version': 1,
    'course_id': courseId,
    'date': date,
  });

  static AttendanceQrPayload? tryParse(String value) {
    try {
      final decoded = jsonDecode(value);
      if (decoded is! Map<String, dynamic> ||
          decoded['type'] != _type ||
          decoded['version'] != 1) {
        return null;
      }

      final courseId = decoded['course_id'];
      final date = decoded['date'];
      if (courseId is! int || courseId <= 0 || date is! String) {
        return null;
      }

      final parsedDate = DateTime.tryParse(date);
      if (parsedDate == null ||
          parsedDate.toIso8601String().substring(0, 10) != date) {
        return null;
      }

      return AttendanceQrPayload(courseId: courseId, date: date);
    } on FormatException {
      return null;
    }
  }
}
