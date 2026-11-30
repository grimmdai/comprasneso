import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:comprasneso/features/auth/presentation/widgets/session_manager_widget.dart';
import 'package:comprasneso/core/services/local_notification_service.dart';
import 'package:comprasneso/core/services/push_notification_service.dart';
import 'features/auth/presentation/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  SystemChrome.setEnabledSystemUIMode(SystemChrome.setEnabledSystemUIMode as SystemUiMode);

  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: "AIzaSyB7DZyZcCJknmr3nP-pPUAPK3wIBWGI7aA",
          appId: "1:361841113097:web:e20cbe4824b574e88620d8",
          messagingSenderId: "361841113097",
          projectId: "compras-neso-app",
          authDomain: "compras-neso-app.firebaseapp.com",
          storageBucket: "compras-neso-app.firebasestorage.app",
        ),
      );
    }
  } catch (e) {
    debugPrint('Error al inicializar Firebase: $e');
  }

  if (!kIsWeb) {
    try {
      final androidPlugin = FlutterLocalNotificationsPlugin()
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();

      await LocalNotificationService.initialize();
      await PushNotificationService.initialize();
    } catch (e) {
      debugPrint('Error al inicializar notificaciones: $e');
    }
  }

  runApp(
    const SessionManagerWidget(
      child: ComprasNesoApp(),
    ),
  );
}

class ComprasNesoApp extends StatelessWidget {
  const ComprasNesoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NESO',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F0F0F),
        primaryColor: const Color(0xFFFAC117),
      ),
      home: const SplashScreen(),
    );
  }
}
