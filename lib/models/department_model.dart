class DepartmentModel {
  final int id;
  final String name;
  final int? headId;
  final String? headName;

  const DepartmentModel({
    required this.id,
    required this.name,
    this.headId,
    this.headName,
  });

  factory DepartmentModel.fromJson(Map<String, dynamic> json) {
    return DepartmentModel(
      id: json['id'] as int,
      name: json['name'] as String,
      headId: json['head_id'] as int?,
      headName: json['head_name'] as String?,
    );
  }
}

// A department head that can be chosen in the form dropdown.
class HeadOption {
  final int id;
  final String name;

  const HeadOption({required this.id, required this.name});

  factory HeadOption.fromJson(Map<String, dynamic> json) {
    return HeadOption(
      id: json['id'] as int,
      name: json['name'] as String,
    );
  }
}
