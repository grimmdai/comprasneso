import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart'; // <-- 1. Importante para usar kIsWeb
import 'package:firebase_core/firebase_core.dart';
import 'package:comprasneso/features/auth/presentation/widgets/session_manager_widget.dart';
import 'package:comprasneso/core/services/local_notification_service.dart';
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
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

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

  // 2. Inicializar notificaciones locales SÓLO si NO estamos en Web (evita el bloqueo en negro)
  if (!kIsWeb) {
    try {
      await LocalNotificationService.initialize();
    } catch (e) {
      debugPrint('Error al inicializar notificaciones locales: $e');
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
