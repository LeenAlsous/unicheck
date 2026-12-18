import '../services/api_service.dart';
import '../services/phone_info.dart';

/// Students checking in to a lecture.
class CheckInApi {
  /// Sends the scanned QR code with the phone's location.
  /// If it's refused, the ApiException message says why (expired code, not in the room...).
  static Future<void> checkIn({
    required String code,
    required double latitude,
    required double longitude,
    required double accuracy,
    required bool isMocked,
  }) async {
    await ApiService.post('/check-ins', {
      'code': code,
      'latitude': latitude,
      'longitude': longitude,
      'accuracy_meters': accuracy,
      'is_mocked': isMocked,
      'device_uid': await PhoneInfo.id(),
    });
  }
}
