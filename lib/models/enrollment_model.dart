class EnrollmentCourse {
  final int id;
  final String code;
  final String name;
  final String? departmentName;
  final String? lecturerName;

  const EnrollmentCourse({
    required this.id,
    required this.code,
    required this.name,
    this.departmentName,
    this.lecturerName,
  });

  factory EnrollmentCourse.fromJson(Map<String, dynamic> json) {
    return EnrollmentCourse(
      id: json['id'] as int,
      code: json['code'] as String,
      name: json['name'] as String,
      departmentName: json['department_name'] as String?,
      lecturerName: json['lecturer_name'] as String?,
    );
  }
}

class EnrollmentStudent {
  final int id;
  final String name;
  final String username;
  final String? departmentName;

  const EnrollmentStudent({
    required this.id,
    required this.name,
    required this.username,
    this.departmentName,
  });

  factory EnrollmentStudent.fromJson(Map<String, dynamic> json) {
    return EnrollmentStudent(
      id: json['id'] as int,
      name: json['name'] as String,
      username: json['username'] as String,
      departmentName: json['department_name'] as String?,
    );
  }
}

class EnrollmentModel {
  final int id;
  final int studentId;
  final String studentName;
  final String studentUsername;
  final int courseId;
  final String courseCode;
  final String courseName;

  const EnrollmentModel({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.studentUsername,
    required this.courseId,
    required this.courseCode,
    required this.courseName,
  });

  factory EnrollmentModel.fromJson(Map<String, dynamic> json) {
    return EnrollmentModel(
      id: json['id'] as int,
      studentId: json['student_id'] as int,
      studentName: json['student_name'] as String,
      studentUsername: json['student_username'] as String,
      courseId: json['course_id'] as int,
      courseCode: json['course_code'] as String,
      courseName: json['course_name'] as String,
    );
  }
}