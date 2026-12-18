/// A course in the catalog (for the admin).
class Course {
  final int id;
  final String code; // e.g. CS330
  final String name;

  Course({required this.id, required this.code, required this.name});

  factory Course.fromJson(Map<String, dynamic> json) {
    return Course(id: json['id'], code: json['code'], name: json['name']);
  }
}
