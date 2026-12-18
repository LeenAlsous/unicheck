import 'attendance_entry.dart';

/// The live attendance list of a lecture, with totals.
class AttendanceList {
  final String sessionStatus; // "open" or "closed"
  final DateTime? closesAt;
  final int enrolled;
  final int present;
  final int absent;
  final int excused;
  final List<AttendanceEntry> students;

  AttendanceList({
    required this.sessionStatus,
    required this.closesAt,
    required this.enrolled,
    required this.present,
    required this.absent,
    required this.excused,
    required this.students,
  });

  factory AttendanceList.fromJson(Map<String, dynamic> json) {
    final session = json['session'];
    final summary = json['summary'];
    final List students = json['students'];

    return AttendanceList(
      sessionStatus: session['status'],
      closesAt: session['closes_at'] == null
          ? null
          : DateTime.parse(session['closes_at']),
      enrolled: summary['enrolled'],
      present: summary['present'],
      absent: summary['absent'],
      excused: summary['excused'],
      students: students.map((json) => AttendanceEntry.fromJson(json)).toList(),
    );
  }
}
