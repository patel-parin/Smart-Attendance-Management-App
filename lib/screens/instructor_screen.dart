import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/session.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../services/location_service.dart';
import '../widgets/qr_display.dart';
import 'login_screen.dart';
import 'history_screen.dart';

class InstructorScreen extends StatefulWidget {
  const InstructorScreen({super.key});

  @override
  State<InstructorScreen> createState() => _InstructorScreenState();
}

class _InstructorScreenState extends State<InstructorScreen> {
  final _subjectCtrl = TextEditingController();
  final _radiusCtrl = TextEditingController(text: '100');
  int _expiryMinutes = 10;
  String? _qrData;
  AttendanceSession? _session;
  bool _loading = false;

  final _auth = AuthService();
  final _firestore = FirestoreService();
  final _loc = LocationService();

  Future<void> _generateQr() async {
    if (_subjectCtrl.text.trim().isEmpty) {
      _showSnack('Enter a subject name');
      return;
    }
    setState(() { _loading = true; _qrData = null; });

    try {
      final pos = await _loc.getCurrentPosition();
      final radius = double.tryParse(_radiusCtrl.text) ?? 100;

      final session = AttendanceSession(
        sessionId: const Uuid().v4(),
        subject: _subjectCtrl.text.trim(),
        instructorId: _auth.userId!,
        instructorName: _auth.userName ?? '',
        expiresAt: DateTime.now().add(Duration(minutes: _expiryMinutes)),
        lat: pos.latitude,
        lng: pos.longitude,
        radiusMeters: radius,
      );

      await _firestore.createSession(session);
      setState(() { _session = session; _qrData = session.toQrString(); });
    } catch (e) {
      _showSnack(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      setState(() => _loading = false);
    }
  }

  void _showSnack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _logout() async {
    await _auth.logout();
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  @override
  void dispose() { _subjectCtrl.dispose(); _radiusCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1626),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A2942),
        title: const Text('Generate QR', style: TextStyle(color: Colors.white)),
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: Colors.white),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const HistoryScreen(isInstructor: true))),
          ),
          IconButton(icon: const Icon(Icons.logout, color: Colors.white), onPressed: _logout),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Session Details',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              _textField(_subjectCtrl, 'Subject / Course Name', Icons.book_outlined),
              const SizedBox(height: 12),
              _textField(_radiusCtrl, 'Allowed Radius (meters)', Icons.radar,
                  type: TextInputType.number),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F1626),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white24),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _expiryMinutes,
                    isExpanded: true,
                    dropdownColor: const Color(0xFF1A2942),
                    style: const TextStyle(color: Colors.white),
                    icon: const Icon(Icons.timer_outlined, color: Colors.white54),
                    items: [5, 10, 15, 30, 60]
                        .map((m) => DropdownMenuItem(value: m, child: Text('Expires in $m minutes')))
                        .toList(),
                    onChanged: (v) => setState(() => _expiryMinutes = v!),
                  ),
                ),
              ),
            ])),
            const SizedBox(height: 16),
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _loading ? null : _generateQr,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2979FF),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: _loading
                    ? const SizedBox(width: 18, height: 18,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.qr_code),
                label: Text(_loading ? 'Generating...' : 'Generate QR Code',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ),
            if (_qrData != null) ...[
              const SizedBox(height: 28),
              Center(child: QrDisplay(data: _qrData!)),
              const SizedBox(height: 16),
              _card(Column(children: [
                _infoRow(Icons.book_outlined, 'Subject', _session!.subject),
                const Divider(color: Colors.white12),
                _infoRow(Icons.timer_outlined, 'Expires',
                    '${_session!.expiresAt.hour.toString().padLeft(2, '0')}:${_session!.expiresAt.minute.toString().padLeft(2, '0')}'),
                const Divider(color: Colors.white12),
                _infoRow(Icons.radar, 'Radius', '${_session!.radiusMeters.toInt()}m'),
              ])),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.orange.withOpacity(0.4)),
                ),
                child: Row(children: [
                  const Icon(Icons.warning_amber, color: Colors.orange, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text('QR expires in $_expiryMinutes minutes.',
                      style: const TextStyle(color: Colors.orange, fontSize: 13))),
                ]),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _card(Widget child) => Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: const Color(0xFF1A2942), borderRadius: BorderRadius.circular(16)),
      child: child);

  Widget _textField(TextEditingController ctrl, String label, IconData icon,
      {TextInputType? type}) {
    return TextField(
      controller: ctrl, keyboardType: type,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label, labelStyle: const TextStyle(color: Colors.white54),
        prefixIcon: Icon(icon, color: Colors.white54), filled: true,
        fillColor: const Color(0xFF0F1626),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Colors.white24)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Colors.white24)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFF2979FF))),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        Icon(icon, color: Colors.white54, size: 18), const SizedBox(width: 10),
        Text('$label:', style: const TextStyle(color: Colors.white54)),
        const Spacer(),
        Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ]));
}
