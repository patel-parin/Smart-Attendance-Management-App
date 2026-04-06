import 'package:hive/hive.dart';

part 'attendance.g.dart';

@HiveType(typeId: 0)
class Attendance extends HiveObject {
  @HiveField(0)
  String sessionId;

  @HiveField(1)
  String studentId;

  @HiveField(2)
  String studentName;

  @HiveField(3)
  String subject;

  @HiveField(4)
  String timestamp;

  @HiveField(5)
  double lat;

  @HiveField(6)
  double lng;

  @HiveField(7)
  bool synced;

  Attendance({
    required this.sessionId,
    required this.studentId,
    required this.studentName,
    required this.subject,
    required this.timestamp,
    required this.lat,
    required this.lng,
    this.synced = false,
  });

  Map<String, dynamic> toMap() => {
        'sessionId': sessionId,
        'studentId': studentId,
        'studentName': studentName,
        'subject': subject,
        'timestamp': timestamp,
        'lat': lat,
        'lng': lng,
      };
}
