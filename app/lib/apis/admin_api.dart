import '../models/models.dart';
import '../services/api_service.dart';

/// Admins: adding users, courses and sections.
class AdminApi {
  /// Users with a role, e.g. "instructor" to choose a section's instructor.
  static Future<List<Student>> getUsers(String role) async {
    final List data = await ApiService.get('/admin/users?role=$role');
    return data.map((json) => Student.fromJson(json)).toList();
  }

  /// Adds a student or instructor. Their first password is their university ID.
  static Future<void> addUser(
    String universityId,
    String name,
    String role,
  ) async {
    await ApiService.post('/admin/users', {
      'university_id': universityId,
      'name': name,
      'role': role,
    });
  }

  static Future<List<Course>> getCourses() async {
    final List data = await ApiService.get('/admin/courses');
    return data.map((json) => Course.fromJson(json)).toList();
  }

  static Future<void> addCourse(
    String code,
    String name,
    int maxAbsences,
  ) async {
    await ApiService.post('/admin/courses', {
      'code': code,
      'name': name,
      'max_absences': maxAbsences,
    });
  }

  static Future<void> addSection({
    required int courseId,
    required String number,
    required String semester,
    required int instructorId,
    required String days,
    required String startTime,
    required String endTime,
    required String building,
    required String roomNumber,
    double? latitude, // optional: the instructor can set it from the room later
    double? longitude,
  }) async {
    final body = <String, dynamic>{
      'course_id': courseId,
      'number': number,
      'semester': semester,
      'instructor_id': instructorId,
      'days': days,
      'start_time': startTime,
      'end_time': endTime,
      'building': building,
      'room_number': roomNumber,
    };
    if (latitude != null && longitude != null) {
      body['latitude'] = latitude;
      body['longitude'] = longitude;
    }
    await ApiService.post('/admin/sections', body);
  }
}
