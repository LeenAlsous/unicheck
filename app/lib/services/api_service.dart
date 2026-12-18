import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// An error from the server. [message] can be shown to the user as it is.
class ApiException implements Exception {
  final String message;
  final int statusCode; // 0 if the server couldn't be reached

  ApiException(this.message, this.statusCode);

  @override
  String toString() => message;
}

/// Talks to the Laravel backend: the address, the login token, and sending requests.
/// The calls themselves (login, sections, ...) are in lib/apis, one file per feature.
class ApiService {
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

  /// The login token, sent with every request. Null when logged out.
  static String? token;

  static Map<String, String> get _headers => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  static Future<dynamic> get(String path) {
    return _send(http.get(Uri.parse(baseUrl + path), headers: _headers));
  }

  static Future<dynamic> post(String path, [Map<String, dynamic>? body]) {
    return _send(
      http.post(
        Uri.parse(baseUrl + path),
        headers: _headers,
        body: jsonEncode(body ?? {}),
      ),
    );
  }

  static Future<dynamic> delete(String path) {
    return _send(http.delete(Uri.parse(baseUrl + path), headers: _headers));
  }

  static Future<dynamic> put(String path, Map<String, dynamic> body) {
    return _send(
      http.put(
        Uri.parse(baseUrl + path),
        headers: _headers,
        body: jsonEncode(body),
      ),
    );
  }

  /// Sends a file (and some text fields) as a form upload.
  static Future<dynamic> upload(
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

  /// Downloads a file (e.g. a photo) as bytes. Throws an [ApiException] with
  /// [errorMessage] if the server doesn't send it.
  static Future<Uint8List> getBytes(
    String path, {
    required String errorMessage,
  }) async {
    http.Response response;
    try {
      response = await http.get(Uri.parse(baseUrl + path), headers: _headers);
    } catch (e) {
      throw ApiException(
        "Can't reach the server. Check your internet connection.",
        0,
      );
    }
    if (response.statusCode != 200) {
      throw ApiException(errorMessage, response.statusCode);
    }
    return response.bodyBytes;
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
}
