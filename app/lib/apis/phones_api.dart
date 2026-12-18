import '../models/models.dart';
import '../services/api_service.dart';

/// Students: the phones they have logged in from.
class PhonesApi {
  /// The phones the student has logged in from.
  static Future<List<Phone>> getMyPhones() async {
    final List data = await ApiService.get('/devices');
    return data.map((json) => Phone.fromJson(json)).toList();
  }

  /// Removes a lost or sold phone: it gets logged out, and another student can use it.
  static Future<void> removePhone(int phoneId) async {
    await ApiService.delete('/devices/$phoneId');
  }
}
