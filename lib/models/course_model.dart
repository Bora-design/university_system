class CourseModel {
  final int id;
  final String code;
  final String name;
  final int? departmentId;
  final String? departmentName;
  final int? lecturerId;
  final String? lecturerName;

  const CourseModel({
    required this.id,
    required this.code,
    required this.name,
    this.departmentId,
    this.departmentName,
    this.lecturerId,
    this.lecturerName,
  });

  factory CourseModel.fromJson(Map<String, dynamic> json) {
    return CourseModel(
      id: json['id'] as int,
      code: json['code'] as String,
      name: json['name'] as String,
      departmentId: json['department_id'] as int?,
      departmentName: json['department_name'] as String?,
      lecturerId: json['lecturer_id'] as int?,
      lecturerName: json['lecturer_name'] as String?,
    );
  }
}

// A lecturer that can be chosen in the form dropdown.
class LecturerOption {
  final int id;
  final String name;

  const LecturerOption({required this.id, required this.name});

  factory LecturerOption.fromJson(Map<String, dynamic> json) {
    return LecturerOption(
      id: json['id'] as int,
      name: json['name'] as String,
    );
  }
}
