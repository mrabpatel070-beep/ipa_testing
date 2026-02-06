import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/device_service.dart';
import '../services/auth_service.dart';

class LoginSessionProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();
  final DeviceService _deviceService = DeviceService();

  StreamSubscription<DocumentSnapshot>? _sessionSubscription;
  bool _isListening = false;

  // Expose state for UI/Debugging if needed
  bool _isForcedLoggedOut = false;
  bool get isForcedLoggedOut => _isForcedLoggedOut;

  void startSessionListener(BuildContext context) async {
    final user = _auth.currentUser;
    if (user == null || _isListening) return;

    _isListening = true;
    final currentDeviceId = await _deviceService.getDeviceId();

    // Listen to the session document
    _sessionSubscription = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('session')
        .doc('active_session')
        .snapshots()
        .listen(
          (snapshot) async {
            if (!snapshot.exists) {
              // No session doc? Maybe deleted. Force logout just in case or ignore?
              // Strict mode: If we expect a session doc to exist for logged in users, we should logout.
              // Let's assume if it doesn't exist, it's fine (maybe legacy user), OR invalid.
              // For STRICT mode, let's just log "No session found" but maybe not force logout immediately unless we are sure.
              // Actually, let's logout if we want to be strict.
              return;
            }

            final data = snapshot.data() as Map<String, dynamic>;
            final isActive = data['isActive'] ?? false;
            final sessionDeviceId = data['deviceId'];

            // If session is marked inactive OR device ID doesn't match current device
            if (!isActive ||
                (sessionDeviceId != null &&
                    sessionDeviceId != currentDeviceId)) {
              await _handleForceLogout(context);
            }
          },
          onError: (e) {
            print('Error listening to session: $e');
          },
        );
  }

  Future<void> _handleForceLogout(BuildContext context) async {
    print('⚠️ FORCE LOGOUT TRIGGERED');
    _isForcedLoggedOut = true;
    notifyListeners();

    // Stop listening to avoid loops
    stopSessionListener();

    // Sign out locally
    await _authService.signOut();

    // Navigate to Login
    if (context.mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'You have been logged out because your account was logged in on another device.',
          ),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 5),
        ),
      );
    }
  }

  void stopSessionListener() {
    _sessionSubscription?.cancel();
    _sessionSubscription = null;
    _isListening = false;
  }

  @override
  void dispose() {
    stopSessionListener();
    super.dispose();
  }
}
