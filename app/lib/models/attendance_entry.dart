/// One row of the live attendance list.
class AttendanceEntry {
  final int studentId;
  final String universityId;
  final String name;
  final String?
  status; // "present", "absent", "excused", or null = not checked in yet
  final List<String> flags; // e.g. ["weak_location_signal"]

  AttendanceEntry({
    required this.studentId,
    required this.universityId,
    required this.name,
    required this.status,
    required this.flags,
  });

  factory AttendanceEntry.fromJson(Map<String, dynamic> json) {
    final student = json['student'];
    final attendance = json['attendance'];

    return AttendanceEntry(
      studentId: student['id'],
      universityId: student['university_id'],
      name: student['name'],
      status: attendance?['status'],
      flags: List<String>.from(attendance?['flags'] ?? []),
    );
  }
}
