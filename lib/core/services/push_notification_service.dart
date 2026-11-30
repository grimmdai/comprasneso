import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'local_notification_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Al incluir "notification" en el payload de FCM HTTP v1, Android/iOS
  // muestran la notificación automáticamente con la app cerrada.
}

class PushNotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static bool _initialized = false;

  static Future<void> initialize() async {
    if (kIsWeb || _initialized) return;
    _initialized = true;

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    await syncTokenForCurrentUser();

    _messaging.onTokenRefresh.listen((newToken) async {
      await _saveTokenToUser(newToken);
    });

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final notif = message.notification;
      if (notif != null) {
        LocalNotificationService.showNotification(
          id: message.hashCode & 0x7FFFFFFF,
          title: notif.title ?? 'NESO',
          body: notif.body ?? '',
        );
      }
    });
  }

  static Future<void> syncTokenForCurrentUser() async {
    if (kIsWeb) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final token = await _messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await _saveTokenToUser(token);
      }
    } catch (e) {
      debugPrint('Error obteniendo FCM token: $e');
    }
  }

  static Future<void> _saveTokenToUser(String token) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || token.trim().isEmpty) return;

    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'fcmToken': token.trim(),
        'fcmTokens': FieldValue.arrayUnion([token.trim()]),
        'fcmUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error guardando FCM token en Firestore: $e');
    }
  }
}
