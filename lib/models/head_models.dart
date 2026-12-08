class HeadCourse {
  final int id;
  final String code;
  final String name;
  final String? lecturerName;

  const HeadCourse({
    required this.id,
    required this.code,
    required this.name,
    this.lecturerName,
  });

  factory HeadCourse.fromJson(Map<String, dynamic> json) {
    return HeadCourse(
      id: json['id'] as int,
      code: json['code'] as String,
      name: json['name'] as String,
      lecturerName: json['lecturer_name'] as String?,
    );
  }
}

// Used for both lecturers and students
class HeadPerson {
  final int id;
  final String name;
  final String username;
  final String? departmentName;

  const HeadPerson({
    required this.id,
    required this.name,
    required this.username,
    this.departmentName,
  });

  factory HeadPerson.fromJson(Map<String, dynamic> json) {
    return HeadPerson(
      id: json['id'] as int,
      name: json['name'] as String,
      username: json['username'] as String,
      departmentName: json['department_name'] as String?,
    );
  }
}

class HeadClassEntry {
  final int id;
  final int courseId;
  final String courseCode;
  final String courseName;
  final String? lecturerName;
  final String day;
  final String startTime;
  final String endTime;
  final String? room;

  const HeadClassEntry({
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

  factory HeadClassEntry.fromJson(Map<String, dynamic> json) {
    return HeadClassEntry(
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

class HeadDepartment {
  final int id;
  final String name;
  final String? headName;

  const HeadDepartment({required this.id, required this.name, this.headName});

  factory HeadDepartment.fromJson(Map<String, dynamic> json) {
    return HeadDepartment(
      id: json['id'] as int,
      name: json['name'] as String,
      headName: json['head_name'] as String?,
    );
  }
}