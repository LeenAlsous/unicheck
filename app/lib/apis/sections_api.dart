import '../models/models.dart';
import '../services/api_service.dart';

/// Sections: the list on the home screens, and (instructors) where and when a section
/// meets and who is in it.
class SectionsApi {
  /// Students get the sections they are enrolled in, instructors the ones they teach.
  static Future<List<Section>> getSections() async {
    final List data = await ApiService.get('/sections');
    return data.map((json) => Section.fromJson(json)).toList();
  }

  /// Instructors: sets where a section meets. [accuracy] is only sent when the instructor
  /// used their current location. Returns the updated section.
  static Future<Section> setSectionLocation({
    required int sectionId,
    required String building,
    required String roomNumber,
    required double latitude,
    required double longitude,
    double? accuracy,
  }) async {
    final body = <String, dynamic>{
      'building': building,
      'room_number': roomNumber,
      'latitude': latitude,
      'longitude': longitude,
    };
    if (accuracy != null) {
      body['accuracy_meters'] = accuracy;
    }

    final data = await ApiService.put('/sections/$sectionId/location', body);
    return Section.fromJson(data);
  }

  /// Instructors: sets when a section meets. [days] is "sun_tue_thu" or "mon_wed";
  /// times are "HH:MM".
  static Future<void> setSectionSchedule(
    int sectionId,
    String days,
    String startTime,
    String endTime,
  ) async {
    await ApiService.put('/sections/$sectionId/schedule', {
      'days': days,
      'start_time': startTime,
      'end_time': endTime,
    });
  }

  /// Instructors: the students in a section.
  static Future<List<Student>> getStudents(int sectionId) async {
    final List data = await ApiService.get('/sections/$sectionId/students');
    return data.map((json) => Student.fromJson(json)).toList();
  }

  /// Instructors: uploads an Excel or CSV file of students (columns "University ID" and
  /// "Name") and adds them to the section.
  static Future<ImportResult> importStudents(
    int sectionId,
    List<int> fileBytes,
    String fileName,
  ) async {
    final data = await ApiService.upload(
      '/sections/$sectionId/students/import',
      fields: {},
      fileField: 'file',
      fileBytes: fileBytes,
      fileName: fileName,
    );
    return ImportResult.fromJson(data);
  }
}
