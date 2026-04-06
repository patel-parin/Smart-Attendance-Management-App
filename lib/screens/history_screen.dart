import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';

class HistoryScreen extends StatelessWidget {
  final bool isInstructor;

  const HistoryScreen({super.key, required this.isInstructor});

  @override
  Widget build(BuildContext context) {
    final userId = AuthService().userId;
    if (userId == null) return const Scaffold(body: Center(child: Text('Not logged in')));

    return Scaffold(
      backgroundColor: const Color(0xFF0F1626),
      appBar: AppBar(
        title: Text(isInstructor ? 'Session History' : 'My Attendance', style: const TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF1A2942),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: isInstructor
            ? FirebaseFirestore.instance
                .collection('sessions')
                .where('instructorId', isEqualTo: userId)
                .orderBy('expiresAt', descending: true)
                .snapshots()
            : FirebaseFirestore.instance
                .collection('attendance')
                .where('studentId', isEqualTo: userId)
                .orderBy('scannedAt', descending: true)
                .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(child: Text('No records found', style: TextStyle(color: Colors.white.withOpacity(0.5))));
          }

          final docs = snapshot.data!.docs;
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index].data() as Map<String, dynamic>;
              if (isInstructor) {
                // Display Session
                final d = DateTime.parse(doc['expiresAt']);
                return Card(
                  color: const Color(0xFF1A2942),
                  child: ListTile(
                    title: Text(doc['subject'], style: const TextStyle(color: Colors.white)),
                    subtitle: Text('Expires: ${d.toLocal()}', style: const TextStyle(color: Colors.white54)),
                    leading: const Icon(Icons.qr_code, color: Colors.blue),
                  ),
                );
              } else {
                // Display Attendance
                final d = DateTime.parse(doc['scannedAt']);
                return Card(
                  color: const Color(0xFF1A2942),
                  child: ListTile(
                    title: Text(doc['subjectName'] ?? 'Unknown Subject', style: const TextStyle(color: Colors.white)),
                    subtitle: Text('Scanned: ${d.toLocal()}', style: const TextStyle(color: Colors.white54)),
                    leading: const Icon(Icons.check_circle, color: Colors.green),
                  ),
                );
              }
            },
          );
        },
      ),
    );
  }
}
