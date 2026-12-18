import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/models.dart';
import '../services/api_service.dart';
import '../services/phone_info.dart';

/// Logging in and out, and changing the password.
class AuthApi {
  static const _storage = FlutterSecureStorage();

  /// Logs in and saves the token on the phone, so the user stays logged in.
  static Future<User> login(String universityId, String password) async {
    final data = await ApiService.post('/auth/login', {
      'university_id': universityId.trim(),
      'password': password,
      'device_uid': await PhoneInfo.id(),
      'device_name': PhoneInfo.name,
    });

    ApiService.token = data['token'];
    await _storage.write(key: 'token', value: ApiService.token);
    return User.fromJson(data['user']);
  }

  /// When the app starts: returns the user if they logged in before, otherwise null.
  static Future<User?> loadSavedLogin() async {
    ApiService.token = await _storage.read(key: 'token');
    if (ApiService.token == null) return null;

    try {
      return User.fromJson(await ApiService.get('/auth/me'));
    } on ApiException catch (e) {
      // 401 means the saved token expired, so they have to log in again.
      if (e.statusCode == 401) {
        ApiService.token = null;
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
    final data = await ApiService.post('/auth/password', {
      'current_password': currentPassword,
      'new_password': newPassword,
      'new_password_confirmation': newPassword,
    });
    return User.fromJson(data);
  }

  static Future<void> logout() async {
    try {
      await ApiService.post('/auth/logout');
    } catch (e) {
      // Log out on the phone anyway, even without internet.
    }
    ApiService.token = null;
    await _storage.delete(key: 'token');
  }
}
