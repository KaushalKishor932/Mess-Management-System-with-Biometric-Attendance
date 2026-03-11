class User {
  final String id;
  final String fullName;
  final String role;
  final bool requiresPasswordReset;

  User({
    required this.id,
    required this.fullName,
    required this.role,
    required this.requiresPasswordReset,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      fullName: json['fullName'],
      role: json['role'],
      requiresPasswordReset: json['requiresPasswordReset'],
    );
  }
}
