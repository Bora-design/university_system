double? _toDouble(dynamic value) =>
    value == null ? null : (value as num).toDouble();

class DashboardTotals {
  final int students;
  final int lecturers;
  final int courses;
  final int enrollments;
  final int departments;

  const DashboardTotals({
    required this.students,
    required this.lecturers,
    required this.courses,
    required this.enrollments,
    required this.departments,
  });

  factory DashboardTotals.fromJson(Map<String, dynamic> json) {
    return DashboardTotals(
      students: json['students'] as int,
      lecturers: json['lecturers'] as int,
      courses: json['courses'] as int,
      enrollments: json['enrollments'] as int,
      // Only the Admin (university) dashboard has this value
      departments: (json['departments'] as int?) ?? 0,
    );
  }
}

class DashboardCourse {
  final int id;
  final String code;
  final String name;
  final String? departmentName;
  final String? lecturerName;
  final int studentCount;
  final double? attendancePercentage;
  final double? averageGrade;

  const DashboardCourse({
    required this.id,
    required this.code,
    required this.name,
    this.departmentName,
    this.lecturerName,
    required this.studentCount,
    this.attendancePercentage,
    this.averageGrade,
  });

  factory DashboardCourse.fromJson(Map<String, dynamic> json) {
    return DashboardCourse(
      id: json['id'] as int,
      code: json['code'] as String,
      name: json['name'] as String,
      departmentName: json['department_name'] as String?,
      lecturerName: json['lecturer_name'] as String?,
      studentCount: json['student_count'] as int,
      attendancePercentage: _toDouble(json['attendance_percentage']),
      averageGrade: _toDouble(json['average_grade']),
    );
  }
}

class DashboardDepartment {
  final int id;
  final String name;
  final String? headName;
  final int students;
  final int lecturers;
  final int courses;

  const DashboardDepartment({
    required this.id,
    required this.name,
    this.headName,
    required this.students,
    required this.lecturers,
    required this.courses,
  });

  factory DashboardDepartment.fromJson(Map<String, dynamic> json) {
    return DashboardDepartment(
      id: json['id'] as int,
      name: json['name'] as String,
      headName: json['head_name'] as String?,
      students: json['students'] as int,
      lecturers: json['lecturers'] as int,
      courses: json['courses'] as int,
    );
  }
}

class DashboardModel {
  final String scope; // 'university' (Admin) or 'department' (Head)
  final String? departmentName;
  final DashboardTotals totals;
  final double? averageAttendance;
  final double? averageGrade;
  final int lowAttendanceStudents;
  final List<DashboardCourse> courses;
  final List<DashboardDepartment> departments; // Admin only

  const DashboardModel({
    required this.scope,
    this.departmentName,
    required this.totals,
    this.averageAttendance,
    this.averageGrade,
    required this.lowAttendanceStudents,
    required this.courses,
    required this.departments,
  });

  factory DashboardModel.fromJson(Map<String, dynamic> json) {
    final department = json['department'] as Map<String, dynamic>?;
    return DashboardModel(
      scope: json['scope'] as String,
      departmentName: department?['name'] as String?,
      totals: DashboardTotals.fromJson(json['totals'] as Map<String, dynamic>),
      averageAttendance: _toDouble(json['average_attendance']),
      averageGrade: _toDouble(json['average_grade']),
      lowAttendanceStudents: json['low_attendance_students'] as int,
      courses: (json['courses'] as List)
          .map((e) => DashboardCourse.fromJson(e as Map<String, dynamic>))
          .toList(),
      departments: ((json['departments'] as List?) ?? [])
          .map((e) => DashboardDepartment.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}