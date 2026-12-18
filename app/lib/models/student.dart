/// A student in a class list.
class Student {
  final int id;
  final String universityId;
  final String name;

  Student({required this.id, required this.universityId, required this.name});

  factory Student.fromJson(Map<String, dynamic> json) {
    return Student(
      id: json['id'],
      universityId: json['university_id'],
      name: json['name'],
    );
  }
}
