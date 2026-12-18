import '../models/models.dart';
import '../services/api_service.dart';

/// Instructors: who came to a lecture, and corrections by hand.
class AttendanceApi {
  /// Who has checked in so far.
  static Future<AttendanceList> getAttendance(int sessionId) async {
    return AttendanceList.fromJson(
      await ApiService.get('/sessions/$sessionId/attendance'),
    );
  }

  /// Sets a student's attendance by hand: "present", "absent" or "excused".
  static Future<void> markAttendance(
    int sessionId,
    int studentId,
    String status,
  ) async {
    await ApiService.put('/sessions/$sessionId/attendance/$studentId', {
      'status': status,
    });
  }
}
