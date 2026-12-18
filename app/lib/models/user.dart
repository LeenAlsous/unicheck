class User {
  final int id;
  final String universityId; // e.g. S0001 or I1001
  final String name;
  final String role; // "student", "instructor" or "admin"
  final bool
  mustChangePassword; // true for new accounts, until they choose a password

  User({
    required this.id,
    required this.universityId,
    required this.name,
    required this.role,
    required this.mustChangePassword,
  });

  bool get isStudent => role == 'student';

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      universityId: json['university_id'],
      name: json['name'],
      role: json['role'],
      mustChangePassword: json['must_change_password'] == true,
    );
  }
}
