class AttendanceSession {
  final String sessionId;
  final String subject;
  final String instructorId;
  final String instructorName;
  final DateTime expiresAt;
  final double lat;
  final double lng;
  final double radiusMeters;

  AttendanceSession({
    required this.sessionId,
    required this.subject,
    required this.instructorId,
    required this.instructorName,
    required this.expiresAt,
    required this.lat,
    required this.lng,
    required this.radiusMeters,
  });

  Map<String, dynamic> toMap() => {
        'sessionId': sessionId,
        'subject': subject,
        'instructorId': instructorId,
        'instructorName': instructorName,
        'expiresAt': expiresAt.toIso8601String(),
        'lat': lat,
        'lng': lng,
        'radiusMeters': radiusMeters,
      };

  factory AttendanceSession.fromMap(Map<String, dynamic> m) => AttendanceSession(
        sessionId: m['sessionId'],
        subject: m['subject'],
        instructorId: m['instructorId'] ?? '',
        instructorName: m['instructorName'] ?? '',
        expiresAt: DateTime.parse(m['expiresAt']),
        lat: (m['lat'] as num).toDouble(),
        lng: (m['lng'] as num).toDouble(),
        radiusMeters: (m['radiusMeters'] as num?)?.toDouble() ?? 100.0,
      );

  /// Encode session data into a QR-friendly string
  String toQrString() =>
      '${sessionId}|${subject}|${expiresAt.toIso8601String()}|${lat}|${lng}|${radiusMeters}';

  /// Decode QR string back into session object
  static AttendanceSession fromQrString(String raw) {
    final parts = raw.split('|');
    if (parts.length < 6) throw const FormatException('Invalid QR data');
    return AttendanceSession(
      sessionId: parts[0],
      subject: parts[1],
      instructorId: '',
      instructorName: '',
      expiresAt: DateTime.parse(parts[2]),
      lat: double.parse(parts[3]),
      lng: double.parse(parts[4]),
      radiusMeters: double.parse(parts[5]),
    );
  }

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}
