/// A lecture, as the instructor sees it (with the secret for the QR code).
class Lecture {
  final int id;
  final String status; // "open" or "closed"
  final DateTime? closesAt; // when check-in ends
  final String? roomName;
  final String qrSecret;
  final int qrStepSeconds; // the QR changes every this many seconds (10)

  // How far the phone's clock is from the server's clock, in milliseconds.
  // The QR code depends on the time, so we use the server's time.
  final int clockOffsetMs;

  Lecture({
    required this.id,
    required this.status,
    required this.closesAt,
    required this.roomName,
    required this.qrSecret,
    required this.qrStepSeconds,
    required this.clockOffsetMs,
  });

  factory Lecture.fromJson(Map<String, dynamic> json) {
    final room = json['room'];
    final int serverTimeMs = json['server_time_ms'];

    return Lecture(
      id: json['id'],
      status: json['status'],
      closesAt: json['closes_at'] == null
          ? null
          : DateTime.parse(json['closes_at']),
      roomName: room == null ? null : '${room['building']} ${room['name']}',
      qrSecret: json['qr_secret'],
      qrStepSeconds: json['qr_step_seconds'],
      clockOffsetMs: serverTimeMs - DateTime.now().millisecondsSinceEpoch,
    );
  }
}
