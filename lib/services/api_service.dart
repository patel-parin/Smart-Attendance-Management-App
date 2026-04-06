import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/session.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── Sessions ──────────────────────────────────────────────

  Future<void> createSession(AttendanceSession session) async {
    await _db.collection('sessions').doc(session.sessionId).set(session.toMap());
  }

  Future<AttendanceSession?> getSession(String sessionId) async {
    final doc = await _db.collection('sessions').doc(sessionId).get();
    if (!doc.exists || doc.data() == null) return null;
    return AttendanceSession.fromMap(doc.data()!);
  }

  // ── Attendance ────────────────────────────────────────────

  /// Marks attendance. Throws if duplicate.
  Future<void> submitAttendance(Map<String, dynamic> data) async {
    final sessionId = data['sessionId'] as String;
    final studentId = data['studentId'] as String;

    // Check duplicate
    final existing = await _db
        .collection('attendance')
        .where('sessionId', isEqualTo: sessionId)
        .where('studentId', isEqualTo: studentId)
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) {
      throw Exception('Attendance already marked on server');
    }

    await _db.collection('attendance').add({
      ...data,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  /// Stream of attendance history for a student
  Stream<QuerySnapshot> getStudentHistory(String studentId) {
    return _db
        .collection('attendance')
        .where('studentId', isEqualTo: studentId)
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  /// All students who attended a session (for instructor)
  Stream<QuerySnapshot> getSessionAttendance(String sessionId) {
    return _db
        .collection('attendance')
        .where('sessionId', isEqualTo: sessionId)
        .snapshots();
  }
}
