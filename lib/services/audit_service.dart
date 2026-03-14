import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

enum AuditAction { create, update, delete }

class AuditService {
  static Future<void> log({
    required String collection,
    required String docId,
    required AuditAction action,
    Map<String, dynamic>? details,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      await FirebaseFirestore.instance.collection('auditLogs').add({
        'uid': user?.uid ?? 'unknown',
        'email': user?.email ?? 'unknown',
        'displayName': user?.displayName ?? user?.email ?? 'unknown',
        'collection': collection,
        'docId': docId,
        'action': action.name, // 'create', 'update', or 'delete'
        'details': details ?? {},
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // Audit failure must never crash the app
    }
  }
}
