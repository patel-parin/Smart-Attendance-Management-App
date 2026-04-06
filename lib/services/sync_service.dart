import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/attendance.dart';
import 'api_service.dart';

class SyncService {
  late StreamSubscription<List<ConnectivityResult>> _sub;
  final FirestoreService _firestore = FirestoreService();

  void init() {
    _sub = Connectivity().onConnectivityChanged.listen((results) async {
      // If we have internet connectity
      if (results.contains(ConnectivityResult.mobile) ||
          results.contains(ConnectivityResult.wifi) ||
          results.contains(ConnectivityResult.ethernet)) {
        await syncPendingData();
      }
    });
  }

  void dispose() {
    _sub.cancel();
  }

  Future<void> syncPendingData() async {
    final box = Hive.box<AttendanceRecord>('attendance');
    final pending = box.values.where((r) => !r.isSynced).toList();

    for (var record in pending) {
      try {
        await _firestore.submitAttendance(record);
        record.isSynced = true;
        record.save();
      } catch (e) {
        print('Failed to sync record: \${record.sessionId} - \$e');
      }
    }
  }
}
