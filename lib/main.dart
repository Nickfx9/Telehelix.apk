import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Added for the Brain
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'dart:async'; // Added for StreamSubscription
import 'screens/splash_screen.dart';
import 'screens/chat_room_screen.dart';
import 'firebase_options.dart';
import 'service/notification_service.dart';

// 1. GLOBAL NAVIGATOR KEY
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// --- THE BRAIN: GLOBAL SESSION LISTENER ---
class SessionBrain {
  static StreamSubscription<DocumentSnapshot>? _subscription;

  static void startWatching(String sessionId) {
    _subscription?.cancel(); // Kill any old watchers

    _subscription = FirebaseFirestore.instance
        .collection('sessions')
        .doc(sessionId)
        .snapshots()
        .listen((doc) async {
          // 👈 ADDED 'async' HERE
          if (!doc.exists) return;

          final data = doc.data() as Map<String, dynamic>;
          final String status = data['status'] ?? 'waiting';

          // If session ends, force navigation out securely
          if (status == 'ended') {
            _subscription?.cancel();

            // Stop any active ringing or call UI
            await FlutterCallkitIncoming.endAllCalls();

            // Securely redirect to Splash/Home
            navigatorKey.currentState?.pushNamedAndRemoveUntil(
              '/',
              (route) => false,
            );
          }
        });
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await NotificationService.initialize();

  await FlutterCallkitIncoming.requestFullIntentPermission();

  runApp(const AfyaConnectApp());
}

class AfyaConnectApp extends StatelessWidget {
  const AfyaConnectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Telehelix',
      theme: ThemeData(
        primaryColor: Colors.blue,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          surface: const Color(0xFFF5F9FF),
        ),
        useMaterial3: true,
      ),
      // Home is set to splash, but the Brain will redirect to '/' (splash) on end call
      home: const SplashScreen(),

      onGenerateRoute: (settings) {
        if (settings.name == '/chat_room_screen') {
          final args = settings.arguments as Map<String, dynamic>?;

          final String id = args?['chatId'] ?? '';
          final String name = args?['senderName'] ?? 'Doctor';

          // 🧠 TRIGGER THE BRAIN: Start watching this sessionId in Firestore
          if (id.isNotEmpty) {
            SessionBrain.startWatching(id);
          }

          return MaterialPageRoute(
            builder: (context) =>
                ChatRoomScreen(receiverId: id, receiverName: name),
          );
        }
        return null;
      },
    );
  }
}
