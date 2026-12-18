class Section {
  final int id;
  final String number;
  final String semester;
  final String courseCode; // e.g. CS330
  final String courseName;
  final String instructorName;
  final int studentsCount;
  // Where the section meets. The instructor's own setting if there is one, otherwise the
  // section's usual room. All null if neither is set.
  final String? building; // e.g. "Science Faculty"
  final String? roomNumber; // e.g. "204"
  final double? latitude; // the point students must be near to check in
  final double? longitude;
  final int maxAbsences; // absences allowed in this course
  final int myAbsences; // students only: how many lectures they missed (excused ones don't count)
  final String? days; // "sun_tue_thu" or "mon_wed", or null if not set
  final String? startTime; // "HH:MM", e.g. "08:00"
  final String? endTime;
  final int? openSessionId; // the lecture running right now, or null
  final bool checkInOpen; // students can scan the QR right now

  Section({
    required this.id,
    required this.number,
    required this.semester,
    required this.courseCode,
    required this.courseName,
    required this.instructorName,
    required this.studentsCount,
    required this.building,
    required this.roomNumber,
    required this.latitude,
    required this.longitude,
    required this.maxAbsences,
    required this.myAbsences,
    required this.days,
    required this.startTime,
    required this.endTime,
    required this.openSessionId,
    required this.checkInOpen,
  });

  /// How many more lectures the student can miss (never below 0).
  int get remainingAbsences =>
      maxAbsences - myAbsences < 0 ? 0 : maxAbsences - myAbsences;

  bool get hasOpenSession => openSessionId != null;

  /// e.g. "Sun, Tue, Thu 08:00-09:00", or null if not set.
  String? get scheduleLabel {
    if (days == null) return null;
    return '${daysLabel(days!)} $startTime-$endTime';
  }

  /// e.g. "Science Faculty 204", or null if not set.
  String? get roomName => building == null ? null : '$building $roomNumber';

  factory Section.fromJson(Map<String, dynamic> json) {
    final room = json['default_room'];
    final session = json['open_session'];
    // The section's own place (set by the admin or its instructor) wins over its usual room.
    final hasOwnPlace = json['building'] != null;
    final hasOwnPoint = json['latitude'] != null;

    return Section(
      id: json['id'],
      number: json['number'],
      semester: json['semester'],
      courseCode: json['course']['code'],
      courseName: json['course']['name'],
      instructorName: json['instructor']['name'],
      studentsCount: json['students_count'] ?? 0,
      building: hasOwnPlace ? json['building'] : room?['building'],
      roomNumber: hasOwnPlace ? json['room_number'] : room?['name'],
      latitude: hasOwnPoint
          ? (json['latitude'] as num).toDouble()
          : (room?['latitude'] as num?)?.toDouble(),
      longitude: hasOwnPoint
          ? (json['longitude'] as num).toDouble()
          : (room?['longitude'] as num?)?.toDouble(),
      maxAbsences: json['course']['max_absences'] ?? 0,
      myAbsences: json['my_absences'] ?? 0,
      days: json['days'],
      startTime: json['start_time'],
      endTime: json['end_time'],
      openSessionId: session?['id'],
      checkInOpen: session != null && session['check_in_open'] == true,
    );
  }
}

/// "sun_tue_thu" -> "Sun, Tue, Thu" and "mon_wed" -> "Mon, Wed".
String daysLabel(String days) {
  return days == 'mon_wed' ? 'Mon, Wed' : 'Sun, Tue, Thu';
}
