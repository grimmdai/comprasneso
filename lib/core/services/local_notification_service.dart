import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class LocalNotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static const String rejectedChannelId = 'neso_rejected_channel_v1';
  static const String approvedChannelId = 'neso_approved_channel_v1';
  static const String walletChannelId = 'neso_wallet_channel_v1';

  static Future<void> initialize() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('ic_stat_neso');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await _notificationsPlugin.initialize(initializationSettings);
  }

  static Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    bool? isApproved,
  }) async {
    String channelId = walletChannelId;
    String channelName = 'Notificaciones de Wallet';
    String channelDescription =
        'Canal para avisos de recargas y estados de wallet';
    RawResourceAndroidNotificationSound? sound;

    if (isApproved == true) {
      channelId = approvedChannelId;
      channelName = 'Aprobaciones NESO';
      channelDescription = 'Notificaciones de pagos y contratos aprobados';
      sound = const RawResourceAndroidNotificationSound('sound_approved');
    } else if (isApproved == false) {
      channelId = rejectedChannelId;
      channelName = 'Rechazos NESO';
      channelDescription = 'Notificaciones de pagos y contratos rechazados';
      sound = const RawResourceAndroidNotificationSound('sound_rejected');
    }

    final AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.max,
      priority: Priority.high,
      icon: 'ic_stat_neso',
      sound: sound,
      playSound: true,
    );

    final NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    await _notificationsPlugin.show(
      id,
      title,
      body,
      platformChannelSpecifics,
    );
  }
}
