class UserModel {
  final int id;
  final String name;
  final String username;
  final String role;
  final int? departmentId;
  final String sessionToken;

  const UserModel({
    required this.id,
    required this.name,
    required this.username,
    required this.role,
    required this.sessionToken,
    this.departmentId,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as int,
      name: json['name'] as String,
      username: json['username'] as String,
      role: json['role'] as String,
      departmentId: json['department_id'] as int?,
      sessionToken: json['session_token'] as String,
    );
  }
}
