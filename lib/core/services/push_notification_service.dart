import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'local_notification_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Al incluir "notification" en el payload de FCM HTTP v1, Android/iOS
  // muestran la notificación automáticamente con la app cerrada.
}

class PushNotificationService {
  static bool _initialized = false;

  static Future<void> initialize() async {
    if (kIsWeb || _initialized) return;
    if (Firebase.apps.isEmpty) {
      debugPrint(
          'Firebase no está inicializado; se omite PushNotificationService.');
      return;
    }

    try {
      final messaging = FirebaseMessaging.instance;
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      await messaging
          .requestPermission(
            alert: true,
            badge: true,
            sound: true,
          )
          .timeout(const Duration(seconds: 8), onTimeout: () {
        throw TimeoutException('Tiempo de espera agotado al pedir permiso FCM');
      });

      _initialized = true;

      unawaited(syncTokenForCurrentUser());

      messaging.onTokenRefresh.listen((newToken) async {
        await _saveTokenToUser(newToken);
      });

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final notif = message.notification;
        if (notif != null) {
          final bool? isApproved =
              _resolveApprovalStatus(message.data, notif.title);

          LocalNotificationService.showNotification(
            id: message.hashCode & 0x7FFFFFFF,
            title: notif.title ?? 'NESO',
            body: notif.body ?? '',
            isApproved: isApproved,
          );
        }
      });
    } catch (e) {
      _initialized = false;
      debugPrint('Error en PushNotificationService.initialize: $e');
    }
  }

  static bool? _resolveApprovalStatus(
    Map<String, dynamic> data,
    String? title,
  ) {
    final rawStatus = (data['status'] ??
            data['type'] ??
            data['event'] ??
            '')
        .toString()
        .toLowerCase()
        .trim();

    if (rawStatus.contains('aprob') ||
        rawStatus.contains('approv') ||
        rawStatus.contains('accept') ||
        rawStatus.contains('valid')) {
      return true;
    }

    if (rawStatus.contains('rechaz') ||
        rawStatus.contains('reject') ||
        rawStatus.contains('declin') ||
        rawStatus.contains('fail')) {
      return false;
    }

    final normalizedTitle = (title ?? '').toLowerCase();
    if (normalizedTitle.contains('aprob')) return true;
    if (normalizedTitle.contains('rechaz')) return false;

    return null;
  }

  static Future<void> syncTokenForCurrentUser() async {
    if (kIsWeb || Firebase.apps.isEmpty) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final token = await FirebaseMessaging.instance
          .getToken()
          .timeout(const Duration(seconds: 8));
      if (token != null && token.isNotEmpty) {
        await _saveTokenToUser(token);
      }
    } catch (e) {
      debugPrint('Error obteniendo FCM token: $e');
    }
  }

  static Future<void> _saveTokenToUser(String token) async {
    if (Firebase.apps.isEmpty) return;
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
