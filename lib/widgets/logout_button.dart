import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class LogoutButton extends StatelessWidget {
  const LogoutButton({super.key});

  Future<void> _handleSecureLogout(BuildContext context) async {
    try {
      // 1. Show a professional "Securing Session..." overlay
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) =>
            const Center(child: CircularProgressIndicator(color: Colors.white)),
      );

      final user = FirebaseAuth.instance.currentUser;

      if (user != null) {
        // 2. THE SECURITY LOCK: Remove only the FCM Token from the User Doc
        // This stops the backend from sending notifications to THIS device.
        // It does NOT delete the user or their data.
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({
              'fcmToken': FieldValue.delete(),
              'lastLogout': FieldValue.serverTimestamp(),
            });

        // 3. WIPE DEVICE CACHE: Tell the phone to forget its own notification token
        await FirebaseMessaging.instance.deleteToken();
      }

      // 4. SIGN OUT: Kill the Firebase Auth Session
      await FirebaseAuth.instance.signOut();

      // 5. REDIRECT: Clear the navigation stack and go to Login
      if (context.mounted) {
        Navigator.of(context).pop(); // Remove loading dialog
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil('/login', (route) => false);
      }

      debugPrint("🔐 Session Closed: Device unlinked successfully.");
    } catch (e) {
      if (context.mounted) Navigator.of(context).pop(); // Remove loading
      debugPrint("❌ Logout Security Error: $e");

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error during secure logout: $e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      // We use a clean, professional icon for the header
      icon: const Icon(Icons.power_settings_new_rounded, color: Colors.white70),
      tooltip: 'Secure Logout',
      onPressed: () => _confirmLogout(context),
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Confirm Logout"),
        content: const Text(
          "For your security, logging out will unlink this device from your medical profile. You will need to log in again to receive alerts.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Stay Logged In"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              Navigator.pop(context);
              _handleSecureLogout(context);
            },
            child: const Text("Logout", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
