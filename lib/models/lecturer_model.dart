class LecturerModel {
  final int id;
  final String name;
  final String username;
  final int? departmentId;
  final String? departmentName;

  const LecturerModel({
    required this.id,
    required this.name,
    required this.username,
    this.departmentId,
    this.departmentName,
  });

  factory LecturerModel.fromJson(Map<String, dynamic> json) {
    return LecturerModel(
      id: json['id'] as int,
      name: json['name'] as String,
      username: json['username'] as String,
      departmentId: json['department_id'] as int?,
      departmentName: json['department_name'] as String?,
    );
  }
}

// A department that can be chosen in the form dropdown.
class DepartmentOption {
  final int id;
  final String name;

  const DepartmentOption({required this.id, required this.name});

  factory DepartmentOption.fromJson(Map<String, dynamic> json) {
    return DepartmentOption(
      id: json['id'] as int,
      name: json['name'] as String,
    );
  }
}
