class TimetableModel {
  final int id;
  final int courseId;
  final String courseCode;
  final String courseName;
  final String? lecturerName;
  final String day;
  final String startTime;
  final String endTime;
  final String? room;

  const TimetableModel({
    required this.id,
    required this.courseId,
    required this.courseCode,
    required this.courseName,
    this.lecturerName,
    required this.day,
    required this.startTime,
    required this.endTime,
    this.room,
  });

  factory TimetableModel.fromJson(Map<String, dynamic> json) {
    return TimetableModel(
      id: json['id'] as int,
      courseId: json['course_id'] as int,
      courseCode: json['course_code'] as String,
      courseName: json['course_name'] as String,
      lecturerName: json['lecturer_name'] as String?,
      day: json['day'] as String,
      startTime: json['start_time'] as String,
      endTime: json['end_time'] as String,
      room: json['room'] as String?,
    );
  }
}

// A course in the dropdown of the add/edit form
class TimetableCourseOption {
  final int id;
  final String code;
  final String name;

  const TimetableCourseOption({
    required this.id,
    required this.code,
    required this.name,
  });

  factory TimetableCourseOption.fromJson(Map<String, dynamic> json) {
    return TimetableCourseOption(
      id: json['id'] as int,
      code: json['code'] as String,
      name: json['name'] as String,
    );
  }
}