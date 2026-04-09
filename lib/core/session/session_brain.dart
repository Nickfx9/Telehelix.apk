import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';

/// THE BRAIN: Manages the global state of the active medical session.
class SessionBrain extends ChangeNotifier {
  String? _activeSessionId;
  StreamSubscription<DocumentSnapshot>? _subscription;
  bool _isRedirecting = false;

  String? get activeSessionId => _activeSessionId;

  // CALL THIS when the user accepts a call or joins a chat
  void startSession(String sessionId, BuildContext context) {
    if (_activeSessionId == sessionId) return;

    _activeSessionId = sessionId;
    _subscription?.cancel();

    // The Brain starts watching Firestore immediately
    _subscription = FirebaseFirestore.instance
        .collection('sessions')
        .doc(sessionId)
        .snapshots()
        .listen((doc) {
          if (!doc.exists) return;

          final data = doc.data() as Map<String, dynamic>;
          final String status = data['status'] ?? 'waiting';

          // 🧠 LOGIC: If the doctor ends the session, kick the patient out
          if (status == 'ended' && !_isRedirecting) {
            _isRedirecting = true;
            _terminateSession(context);
          }
        });

    notifyListeners();
  }

  void _terminateSession(BuildContext context) {
    _activeSessionId = null;
    _subscription?.cancel();
    _isRedirecting = false;

    // Securely navigate back to Home and clear the stack
    Navigator.of(context).pushNamedAndRemoveUntil('/home', (route) => false);
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
