class DepartmentHeadModel {
  final int id;
  final String name;
  final String username;
  final int? departmentId;
  final String? departmentName;

  const DepartmentHeadModel({
    required this.id,
    required this.name,
    required this.username,
    this.departmentId,
    this.departmentName,
  });

  factory DepartmentHeadModel.fromJson(Map<String, dynamic> json) {
    return DepartmentHeadModel(
      id: json['id'] as int,
      name: json['name'] as String,
      username: json['username'] as String,
      departmentId: json['department_id'] as int?,
      departmentName: json['department_name'] as String?,
    );
  }
}
