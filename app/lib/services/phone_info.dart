import 'package:flutter/foundation.dart';
import 'package:flutter_udid/flutter_udid.dart';

/// What the app tells the server about this phone, when logging in and checking in.
class PhoneInfo {
  /// The phone's ID: a hash of the phone's built-in ID, so it stays the same even if the
  /// app is deleted and installed again. The server uses it so that one phone can only
  /// be used by one student. Null on the web (instructors don't need it).
  static Future<String?> id() async {
    if (kIsWeb) return null;
    return FlutterUdid.consistentUdid;
  }

  static String get name {
    if (kIsWeb) return 'Web browser';
    return defaultTargetPlatform == TargetPlatform.iOS
        ? 'iPhone'
        : 'Android phone';
  }
}
