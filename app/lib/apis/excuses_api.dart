import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/api_service.dart';

/// Excuses: students send them with a photo, instructors approve or reject them.
class ExcusesApi {
  /// Students get their own excuses for this section; instructors get everyone's.
  static Future<List<Excuse>> getExcuses(int sectionId) async {
    final List data = await ApiService.get('/sections/$sectionId/excuses');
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
    await ApiService.upload(
      '/sections/$sectionId/excuses',
      fields: {'date': day, 'reason': reason, 'note': note},
      fileField: 'photo',
      fileBytes: photoBytes,
      fileName: photoName,
    );
  }

  /// The photo of an excuse, as image bytes.
  static Future<Uint8List> getExcusePhoto(int excuseId) {
    return ApiService.getBytes(
      '/excuses/$excuseId/photo',
      errorMessage: "Couldn't load the photo.",
    );
  }

  /// Instructors: [status] is "approved" or "rejected".
  static Future<void> reviewExcuse(int excuseId, String status) async {
    await ApiService.post('/excuses/$excuseId/review', {'status': status});
  }
}
