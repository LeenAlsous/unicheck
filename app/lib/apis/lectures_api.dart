import '../models/models.dart';
import '../services/api_service.dart';

/// Instructors: starting and ending lectures.
class LecturesApi {
  /// Starts a lecture (check-in opens for 15 minutes). Returns the lecture's ID.
  static Future<int> startLecture(int sectionId) async {
    final data = await ApiService.post('/sections/$sectionId/sessions');
    return data['id'];
  }

  /// A lecture with its QR secret.
  static Future<Lecture> getLecture(int sessionId) async {
    return Lecture.fromJson(await ApiService.get('/sessions/$sessionId'));
  }

  /// Ends the lecture. Students who didn't check in are marked absent.
  static Future<void> endLecture(int sessionId) async {
    await ApiService.post('/sessions/$sessionId/close');
  }
}
