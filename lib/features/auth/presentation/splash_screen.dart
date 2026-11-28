import 'package:flutter/material.dart';
import 'package:comprasneso/features/auth/presentation/login_screen.dart';
import '../../../../core/constants/app_colors.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateToLogin();
  }

  Future<void> _navigateToLogin() async {
    // 2 segundos de presentación
    await Future.delayed(const Duration(seconds: 2));

    if (mounted) {
      // Siempre enviamos al Login / QuickLogin para que el usuario se autentique o valide biometría/contraseña
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NesoColors.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/splash_screen_logo.png',
              width: 190,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Text(
                'NESO',
                style: TextStyle(
                  color: NesoColors.primary,
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 30),
            const CircularProgressIndicator(
              color: NesoColors.primary,
              strokeWidth: 2.5,
            ),
          ],
        ),
      ),
    );
  }
}
