import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_udid/flutter_udid.dart';
import 'package:http/http.dart' as http;

import '../models/models.dart';

/// An error from the server. [message] can be shown to the user as it is.
class ApiException implements Exception {
  final String message;
  final int statusCode; // 0 if the server couldn't be reached

  ApiException(this.message, this.statusCode);

  @override
  String toString() => message;
}

/// All the calls to the Laravel backend.
class Api {
  /// The backend address. On a real phone, pass your computer's IP:
  /// flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8000/api
  static String get baseUrl {
    const fromCommandLine = String.fromEnvironment('API_BASE_URL');
    if (fromCommandLine.isNotEmpty) return fromCommandLine;

    // The Android emulator reaches your computer at 10.0.2.2, not localhost.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api';
    }
    return 'http://localhost:8000/api';
  }

  static const _storage = FlutterSecureStorage();

  /// The login token, sent with every request. Null when logged out.
  static String? token;

  static Map<String, String> get _headers => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  static Future<dynamic> _get(String path) {
    return _send(http.get(Uri.parse(baseUrl + path), headers: _headers));
  }

  static Future<dynamic> _post(String path, [Map<String, dynamic>? body]) {
    return _send(
      http.post(
        Uri.parse(baseUrl + path),
        headers: _headers,
        body: jsonEncode(body ?? {}),
      ),
    );
  }

  static Future<dynamic> _delete(String path) {
    return _send(http.delete(Uri.parse(baseUrl + path), headers: _headers));
  }

  static Future<dynamic> _put(String path, Map<String, dynamic> body) {
    return _send(
      http.put(
        Uri.parse(baseUrl + path),
        headers: _headers,
        body: jsonEncode(body),
      ),
    );
  }

  /// Sends a file (and some text fields) as a form upload.
  static Future<dynamic> _upload(
    String path, {
    required Map<String, String> fields,
    required String fileField,
    required List<int> fileBytes,
    required String fileName,
  }) {
    final request = http.MultipartRequest('POST', Uri.parse(baseUrl + path));
    request.headers.addAll(_headers);
    request.headers.remove(
      'Content-Type',
    ); // the request sets its own for file uploads
    request.fields.addAll(fields);
    request.files.add(
      http.MultipartFile.fromBytes(fileField, fileBytes, filename: fileName),
    );

    return _send(request.send().then(http.Response.fromStream));
  }

  /// Waits for the response and returns its JSON, or throws an [ApiException].
  static Future<dynamic> _send(Future<http.Response> request) async {
    http.Response response;
    try {
      response = await request.timeout(const Duration(seconds: 15));
    } catch (e) {
      throw ApiException(
        "Can't reach the server. Check your internet connection.",
        0,
      );
    }

    final data = response.body.isEmpty ? null : jsonDecode(response.body);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    // The backend sends a "message" we can show, e.g. "This QR code has expired."
    if (response.statusCode < 500 && data is Map && data['message'] != null) {
      throw ApiException(data['message'], response.statusCode);
    }
    throw ApiException(
      'Something went wrong on the server. Please try again.',
      response.statusCode,
    );
  }

  /// The phone's ID: a hash of the phone's built-in ID, so it stays the same even if the
  /// app is deleted and installed again. The server uses it so that one phone can only
  /// be used by one student. Null on the web (instructors don't need it).
  static Future<String?> phoneId() async {
    if (kIsWeb) return null;
    return FlutterUdid.consistentUdid;
  }

  static String get phoneName {
    if (kIsWeb) return 'Web browser';
    return defaultTargetPlatform == TargetPlatform.iOS
        ? 'iPhone'
        : 'Android phone';
  }

  /// Logs in and saves the token on the phone, so the user stays logged in.
  static Future<User> login(String universityId, String password) async {
    final data = await _post('/auth/login', {
      'university_id': universityId.trim(),
      'password': password,
      'device_uid': await phoneId(),
      'device_name': phoneName,
    });

    token = data['token'];
    await _storage.write(key: 'token', value: token);
    return User.fromJson(data['user']);
  }

  /// When the app starts: returns the user if they logged in before, otherwise null.
  static Future<User?> loadSavedLogin() async {
    token = await _storage.read(key: 'token');
    if (token == null) return null;

    try {
      return User.fromJson(await _get('/auth/me'));
    } on ApiException catch (e) {
      // 401 means the saved token expired, so they have to log in again.
      if (e.statusCode == 401) {
        token = null;
        await _storage.delete(key: 'token');
        return null;
      }
      rethrow;
    }
  }

  /// Changes the user's password. Returns the updated user.
  static Future<User> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    final data = await _post('/auth/password', {
      'current_password': currentPassword,
      'new_password': newPassword,
      'new_password_confirmation': newPassword,
    });
    return User.fromJson(data);
  }

  static Future<void> logout() async {
    try {
      await _post('/auth/logout');
    } catch (e) {
      // Log out on the phone anyway, even without internet.
    }
    token = null;
    await _storage.delete(key: 'token');
  }

  /// Students get the sections they are enrolled in, instructors the ones they teach.
  static Future<List<Section>> getSections() async {
    final List data = await _get('/sections');
    return data.map((json) => Section.fromJson(json)).toList();
  }

  // ---------- Students ----------

  /// Sends the scanned QR code with the phone's location.
  /// If it's refused, the ApiException message says why (expired code, not in the room...).
  static Future<void> checkIn({
    required String code,
    required double latitude,
    required double longitude,
    required double accuracy,
    required bool isMocked,
  }) async {
    await _post('/check-ins', {
      'code': code,
      'latitude': latitude,
      'longitude': longitude,
      'accuracy_meters': accuracy,
      'is_mocked': isMocked,
      'device_uid': await phoneId(),
    });
  }

  /// The phones the student has logged in from.
  static Future<List<Phone>> getMyPhones() async {
    final List data = await _get('/devices');
    return data.map((json) => Phone.fromJson(json)).toList();
  }

  /// Removes a lost or sold phone: it gets logged out, and another student can use it.
  static Future<void> removePhone(int phoneId) async {
    await _delete('/devices/$phoneId');
  }

  // ---------- Instructors ----------

  /// Sets where a section meets. [accuracy] is only sent when the instructor used their
  /// current location. Returns the updated section.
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

    final data = await _put('/sections/$sectionId/location', body);
    return Section.fromJson(data);
  }

  /// Sets when a section meets. [days] is "sun_tue_thu" or "mon_wed"; times are "HH:MM".
  static Future<void> setSectionSchedule(
    int sectionId,
    String days,
    String startTime,
    String endTime,
  ) async {
    await _put('/sections/$sectionId/schedule', {
      'days': days,
      'start_time': startTime,
      'end_time': endTime,
    });
  }

  /// The students in a section.
  static Future<List<Student>> getStudents(int sectionId) async {
    final List data = await _get('/sections/$sectionId/students');
    return data.map((json) => Student.fromJson(json)).toList();
  }

  /// Uploads an Excel or CSV file of students (columns "University ID" and "Name")
  /// and adds them to the section.
  static Future<ImportResult> importStudents(
    int sectionId,
    List<int> fileBytes,
    String fileName,
  ) async {
    final data = await _upload(
      '/sections/$sectionId/students/import',
      fields: {},
      fileField: 'file',
      fileBytes: fileBytes,
      fileName: fileName,
    );
    return ImportResult.fromJson(data);
  }

  /// Starts a lecture (check-in opens for 15 minutes). Returns the lecture's ID.
  static Future<int> startLecture(int sectionId) async {
    final data = await _post('/sections/$sectionId/sessions');
    return data['id'];
  }

  /// A lecture with its QR secret.
  static Future<Lecture> getLecture(int sessionId) async {
    return Lecture.fromJson(await _get('/sessions/$sessionId'));
  }

  /// Who has checked in so far.
  static Future<AttendanceList> getAttendance(int sessionId) async {
    return AttendanceList.fromJson(
      await _get('/sessions/$sessionId/attendance'),
    );
  }

  /// Ends the lecture. Students who didn't check in are marked absent.
  static Future<void> endLecture(int sessionId) async {
    await _post('/sessions/$sessionId/close');
  }

  /// Sets a student's attendance by hand: "present", "absent" or "excused".
  static Future<void> markAttendance(
    int sessionId,
    int studentId,
    String status,
  ) async {
    await _put('/sessions/$sessionId/attendance/$studentId', {
      'status': status,
    });
  }

  // ---------- Excuses ----------

  /// Students get their own excuses for this section; instructors get everyone's.
  static Future<List<Excuse>> getExcuses(int sectionId) async {
    final List data = await _get('/sections/$sectionId/excuses');
    return data.map((json) => Excuse.fromJson(json)).toList();
  }

  /// Sends an excuse for missing the lectures on [date], with a photo of the document.
  /// [reason] is "medical", "exam" or "other".
  static Future<void> submitExcuse({
    required int sectionId,
    required DateTime date,
    required String reason,
    required String note,
    required List<int> photoBytes,
    required String photoName,
  }) async {
    final day =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    await _upload(
      '/sections/$sectionId/excuses',
      fields: {'date': day, 'reason': reason, 'note': note},
      fileField: 'photo',
      fileBytes: photoBytes,
      fileName: photoName,
    );
  }

  /// The photo of an excuse, as image bytes.
  static Future<Uint8List> getExcusePhoto(int excuseId) async {
    http.Response response;
    try {
      response = await http.get(
        Uri.parse('$baseUrl/excuses/$excuseId/photo'),
        headers: _headers,
      );
    } catch (e) {
      throw ApiException(
        "Can't reach the server. Check your internet connection.",
        0,
      );
    }
    if (response.statusCode != 200) {
      throw ApiException("Couldn't load the photo.", response.statusCode);
    }
    return response.bodyBytes;
  }

  /// Instructors: [status] is "approved" or "rejected".
  static Future<void> reviewExcuse(int excuseId, String status) async {
    await _post('/excuses/$excuseId/review', {'status': status});
  }

  // ---------- Admin ----------

  /// Users with a role, e.g. "instructor" to choose a section's instructor.
  static Future<List<Student>> getUsers(String role) async {
    final List data = await _get('/admin/users?role=$role');
    return data.map((json) => Student.fromJson(json)).toList();
  }

  /// Adds a student or instructor. Their first password is their university ID.
  static Future<void> addUser(
    String universityId,
    String name,
    String role,
  ) async {
    await _post('/admin/users', {
      'university_id': universityId,
      'name': name,
      'role': role,
    });
  }

  static Future<List<Course>> getCourses() async {
    final List data = await _get('/admin/courses');
    return data.map((json) => Course.fromJson(json)).toList();
  }

  static Future<void> addCourse(
    String code,
    String name,
    int maxAbsences,
  ) async {
    await _post('/admin/courses', {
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
    await _post('/admin/sections', body);
  }
}
