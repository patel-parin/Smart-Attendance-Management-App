import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:hive/hive.dart';
import '../models/attendance.dart';
import '../models/session.dart';
import '../services/auth_service.dart';
import '../services/location_service.dart';
import '../services/sync_service.dart';
import 'login_screen.dart';
import 'history_screen.dart';

class StudentScreen extends StatefulWidget {
  const StudentScreen({super.key});

  @override
  State<StudentScreen> createState() => _StudentScreenState();
}

class _StudentScreenState extends State<StudentScreen> {
  bool _processed = false;
  String _statusMsg = '';
  Color _statusColor = Colors.white54;
  final _qrTextCtrl = TextEditingController();

  final _auth = AuthService();
  final _loc = LocationService();
  final _sync = SyncService();

  Future<void> _processQr(String raw) async {
    if (_processed) return;
    setState(() { _processed = true; _statusMsg = 'Processing...'; _statusColor = Colors.white54; });

    try {
      final session = AttendanceSession.fromQrString(raw.trim());
      if (session.isExpired) throw Exception('QR has expired');

      setState(() => _statusMsg = 'Checking location...');
      final pos = await _loc.getCurrentPosition();
      final ok = _loc.isWithinRadius(
        userLat: pos.latitude, userLng: pos.longitude,
        targetLat: session.lat, targetLng: session.lng,
        radiusMeters: session.radiusMeters,
      );
      if (!ok) throw Exception('Outside allowed area (${session.radiusMeters.toInt()}m radius)');

      final uid = _auth.userId!;
      final name = _auth.userName ?? '';
      final box = Hive.box<Attendance>('attendance');
      if (box.values.any((a) => a.sessionId == session.sessionId && a.studentId == uid)) {
        throw Exception('Already marked for this session');
      }

      await box.add(Attendance(
        sessionId: session.sessionId, studentId: uid, studentName: name,
        subject: session.subject, timestamp: DateTime.now().toIso8601String(),
        lat: pos.latitude, lng: pos.longitude, synced: false,
      ));

      await _sync.syncPending();
      setState(() {
        _statusMsg = '✅ Attendance marked for "${session.subject}"';
        _statusColor = Colors.greenAccent;
      });
    } catch (e) {
      setState(() {
        _statusMsg = '❌ ${e.toString().replaceFirst('Exception: ', '')}';
        _statusColor = Colors.redAccent;
        _processed = false;
      });
    }
  }

  void _reset() => setState(() { _processed = false; _statusMsg = ''; _qrTextCtrl.clear(); });

  Future<void> _logout() async {
    await _auth.logout();
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  @override
  void dispose() { _qrTextCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1626),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A2942),
        title: const Text('Mark Attendance', style: TextStyle(color: Colors.white)),
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: Colors.white),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const HistoryScreen(isInstructor: false))),
          ),
          IconButton(icon: const Icon(Icons.logout, color: Colors.white), onPressed: _logout),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: _processed
                ? Container(
                    color: Colors.black,
                    child: const Center(
                        child: Icon(Icons.qr_code_scanner, size: 80, color: Colors.white24)))
                : MobileScanner(
                    onDetect: (capture) {
                      final val = capture.barcodes.firstOrNull?.rawValue;
                      if (val != null) _processQr(val);
                    },
                  ),
          ),
          Expanded(
            flex: 2,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(28),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (_statusMsg.isNotEmpty)
                  Text(_statusMsg,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _statusColor, fontSize: 16)),
                if (_statusMsg.isEmpty)
                  const Text('Point camera at QR code',
                      style: TextStyle(color: Colors.white54, fontSize: 16)),
                const SizedBox(height: 24),
                if (_processed)
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    ElevatedButton.icon(
                      onPressed: _reset,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2979FF),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                      icon: const Icon(Icons.qr_code_scanner, size: 18),
                      label: const Text('Scan Again'),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const HistoryScreen(isInstructor: false))),
                      style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white24),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                      icon: const Icon(Icons.history, size: 18),
                      label: const Text('History'),
                    ),
                  ]),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
