import 'package:ums_app/models/course_model.dart';

class StudentModel {
  final int id;
  final String name;
  final String username;
  final int? departmentId;
  final String? departmentName;
  final String? email;

  const StudentModel({
    required this.id,
    required this.name,
    required this.username,
    this.departmentId,
    this.departmentName,
    this.email,
  });

  factory StudentModel.fromJson(Map<String, dynamic> json) {
    return StudentModel(
      id: json['id'] as int,
      name: json['name'] as String,
      username: json['username'] as String,
      departmentId: json['department_id'] as int?,
      departmentName: json['department_name'] as String?,
      email: json['email'] as String?,
    );
  }
}

class StudentProfile {
  final int id;
  final String name;
  final String username;
  final String? email;
  final String? phone;
  final String? address;
  final String? profilePicture;

  const StudentProfile({
    required this.id,
    required this.name,
    required this.username,
    this.email,
    this.phone,
    this.address,
    this.profilePicture,
  });

  factory StudentProfile.fromJson(Map<String, dynamic> json) {
    return StudentProfile(
      id: json['id'] as int,
      name: json['name'] as String,
      username: json['username'] as String,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      address: json['address'] as String?,
      profilePicture: json['profile_picture'] as String?,
    );
  }
}

class StudentAttendanceSummary {
  final int courseId;
  final String courseCode;
  final String courseName;
  final int present;
  final int late;
  final int absent;
  final int total;
  final double? percentage;
  final bool lowAttendance;

  const StudentAttendanceSummary({
    required this.courseId,
    required this.courseCode,
    required this.courseName,
    required this.present,
    required this.late,
    required this.absent,
    required this.total,
    required this.percentage,
    required this.lowAttendance,
  });

  factory StudentAttendanceSummary.fromJson(Map<String, dynamic> json) {
    return StudentAttendanceSummary(
      courseId: json['course_id'] as int,
      courseCode: json['course_code'] as String,
      courseName: json['course_name'] as String,
      present: json['present'] as int,
      late: json['late'] as int,
      absent: json['absent'] as int,
      total: json['total'] as int,
      percentage: (json['percentage'] as num?)?.toDouble(),
      lowAttendance: json['low_attendance'] as bool,
    );
  }
}

class StudentGradeSummary {
  final int courseId;
  final String courseCode;
  final String courseName;
  final double? midterm;
  final double? finalScore;
  final double? total;
  final String? letter;
  final double? points;

  const StudentGradeSummary({
    required this.courseId,
    required this.courseCode,
    required this.courseName,
    this.midterm,
    this.finalScore,
    this.total,
    this.letter,
    this.points,
  });

  factory StudentGradeSummary.fromJson(Map<String, dynamic> json) {
    double? optionalDouble(String key) =>
        json[key] == null ? null : (json[key] as num).toDouble();

    return StudentGradeSummary(
      courseId: json['course_id'] as int,
      courseCode: json['course_code'] as String,
      courseName: json['course_name'] as String,
      midterm: optionalDouble('midterm'),
      finalScore: optionalDouble('final'),
      total: optionalDouble('total'),
      letter: json['letter'] as String?,
      points: optionalDouble('points'),
    );
  }
}

class StudentDashboardData {
  final List<CourseModel> courses;
  final List<StudentAttendanceSummary> attendance;
  final List<StudentGradeSummary> grades;
  final double? gpa;

  const StudentDashboardData({
    required this.courses,
    required this.attendance,
    required this.grades,
    this.gpa,
  });
}

// A department in the dropdown of the add/edit form
class StudentDepartmentOption {
  final int id;
  final String name;

  const StudentDepartmentOption({required this.id, required this.name});

  factory StudentDepartmentOption.fromJson(Map<String, dynamic> json) {
    return StudentDepartmentOption(
      id: json['id'] as int,
      name: json['name'] as String,
    );
  }
}
