import 'package:firebase_core/firebase_core.dart'; // REQUIRED for initializeApp
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:flutter_callkit_incoming/entities/entities.dart';
import '../main.dart'; // Access global navigatorKey
import '../screens/video_call_screen.dart';
import 'dart:async';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // 🛑 CRITICAL FIX: Initialize Firebase for the background isolate
  await Firebase.initializeApp();

  debugPrint("Handling background message: ${message.messageId}");
  if (message.data['type'] == 'VIDEO_CALL') {
    await NotificationService.showCallKit(message);
  }
}

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    NotificationSettings settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      String? token = await _messaging.getToken();
      if (token != null) {
        await saveTokenToFirestore(token);
      }
    }

    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings();

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (response.payload != null) {
          _handlePayloadNavigation(response.payload!);
        }
      },
    );

    FlutterCallkitIncoming.onEvent.listen((event) {
      switch (event!.event) {
        case Event.actionCallAccept:
          _navigateToVideo(
            event.body['extra']['appointmentId'],
            event.body['nameCaller'],
            token: event.body['extra']['agoraToken'],
            channel: event.body['extra']['channelName'],
          );
          break;
        default:
          break;
      }
    });

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (message.data['type'] == 'VIDEO_CALL') {
        showCallKit(message);
      } else {
        _showForegroundNotification(message);
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _handleNotificationClick(message);
    });
  }

  /// --- CALL UI ENGINE (Hardened for Instant Cancellations) ---
  static Future<void> showCallKit(RemoteMessage message) async {
    final String appointmentId = message.data['appointmentId'] ?? 'id';
    final String doctorName = message.data['doctorName'] ?? 'Doctor';

    // 🛑 1. THE ATOMIC VALIDATOR: Pre-ring check
    // Updated to 'appointments' collection to fix the 404 mismatch
    try {
      final doc = await FirebaseFirestore.instance
          .collection('appointments')
          .doc(appointmentId)
          .get();

      if (!doc.exists || (doc.data()?['status'] ?? 'waiting') == 'ended') {
        debugPrint(
          "🚫 Race Condition Won: Call blocked because session is already ended.",
        );
        return;
      }
    } catch (e) {
      debugPrint("Atomic Validator Error: $e");
    }

    // 🛡️ 2. THE LIVE KILL-SWITCH
    StreamSubscription<DocumentSnapshot>? ringingSubscription;
    ringingSubscription = FirebaseFirestore.instance
        .collection('appointments')
        .doc(appointmentId)
        .snapshots()
        .listen((doc) async {
          if (doc.exists) {
            final String status = doc.data()?['status'] ?? 'waiting';
            if (status == 'ended') {
              debugPrint("🛑 Doctor clicked END mid-ring. Killing CallKit.");
              await FlutterCallkitIncoming.endAllCalls();
              ringingSubscription?.cancel();
            }
          }
        });

    // 3. 📞 TRIGGER THE CALL UI
    CallKitParams params = CallKitParams(
      id: appointmentId,
      nameCaller: "Dr. $doctorName",
      appName: 'Afya Connect',
      type: 1,
      handle: 'Incoming Medical Consultation',
      textAccept: 'Accept',
      textDecline: 'Decline',
      duration: 30000,
      extra: <String, dynamic>{
        'appointmentId': appointmentId,
        'agoraToken': message.data['agoraToken'],
        'channelName': message.data['channelName'],
      },
      android: const AndroidParams(
        isCustomNotification: true,
        isShowLogo: false,
        ringtonePath: 'system_ringtone_default',
        backgroundColor: '#09121F',
        actionColor: '#4CAF50',
        incomingCallNotificationChannelName: "Incoming Call",
        isShowFullLockedScreen: true,
      ),
    );

    await FlutterCallkitIncoming.showCallkitIncoming(params);

    Future.delayed(const Duration(seconds: 31), () {
      ringingSubscription?.cancel();
    });
  }

  static void _handlePayloadNavigation(String payload) {
    List<String> parts = payload.split('|');
    if (parts.length >= 6 && parts[0] == "VIDEO_CALL") {
      _navigateToVideo(parts[1], parts[2], token: parts[4], channel: parts[5]);
    } else if (parts.length >= 4) {
      _navigateToVideo(
        parts[0],
        parts[1],
        collectionPath: parts[2],
        targetUserId: parts[3],
      );
    }
  }

  static void _navigateToVideo(
    String appointmentId,
    String doctorName, {
    String collectionPath = 'appointments',
    String? targetUserId,
    String? token,
    String? channel,
  }) {
    final String? currentUid = FirebaseAuth.instance.currentUser?.uid;

    if (targetUserId != null && targetUserId.isNotEmpty) {
      if (currentUid != targetUserId) return;
    }

    if (appointmentId.isEmpty) return;

    navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (context) => VideoConsultationScreen(
          sessionId: channel ?? appointmentId,
          doctorName: doctorName,
          appId: '',
          token: token ?? '',
          collectionPath: collectionPath,
        ),
      ),
    );
  }

  static void _handleNotificationClick(RemoteMessage message) {
    final String type = message.data['type'] ?? '';

    if (type == 'VIDEO_CALL') {
      _navigateToVideo(
        message.data['appointmentId'] ?? '',
        message.data['doctorName'] ?? 'Doctor',
        token: message.data['agoraToken'],
        channel: message.data['channelName'],
      );
    } else if (type == 'appointment_start') {
      _navigateToVideo(
        message.data['appointmentId'] ?? '',
        message.data['doctorName'] ?? 'Doctor',
        collectionPath: message.data['collectionPath'] ?? 'appointments',
        targetUserId: message.data['targetUserId'],
      );
    }
  }

  static void _showForegroundNotification(RemoteMessage message) {
    RemoteNotification? notification = message.notification;
    if (notification == null) return;

    final String type = message.data['type'] ?? '';
    final String appointmentId = message.data['appointmentId'] ?? '';
    final String doctorName = message.data['doctorName'] ?? 'Doctor';

    String payload = type == "VIDEO_CALL"
        ? "VIDEO_CALL|$appointmentId|$doctorName|none|${message.data['agoraToken']}|${message.data['channelName']}"
        : "$appointmentId|$doctorName|${message.data['collectionPath'] ?? 'appointments'}|${message.data['targetUserId'] ?? ''}";

    _localNotifications.show(
      id: notification.hashCode,
      title: notification.title,
      body: notification.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'afya_connect_channel',
          'Medical Alerts',
          importance: Importance.max,
          priority: Priority.high,
          fullScreenIntent: type == "VIDEO_CALL",
          category: type == "VIDEO_CALL"
              ? AndroidNotificationCategory.call
              : null,
          icon: '@mipmap/ic_launcher',
        ),
      ),
      payload: payload,
    );
  }

  static Future<void> saveTokenToFirestore(String token) async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'fcmToken': token,
      }, SetOptions(merge: true));
    }
  }
}
