import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/services/biometric_service.dart';
import 'package:comprasneso/features/auth/data/session_service.dart';

class BiometricPromptHelper {
  static final BiometricService _biometricService = BiometricService();

  static Future<void> promptAfterLogin(
    BuildContext context, {
    required String name,
    required String email,
    String? authEmail,
    String? photoUrl,
    String? password,
    bool isGoogleAccount = false,
  }) async {
    final cleanPass = (password ?? '').trim();

    await SessionService.saveSession(
      name: name,
      email: email,
      authEmail: authEmail,
      profilePicUrl: photoUrl,
      password: cleanPass.isNotEmpty ? cleanPass : null,
    );

    if (!context.mounted) return;

    final prefs = await SharedPreferences.getInstance();
    if (isGoogleAccount) {
      await prefs.setBool('neso_google_linked', true);
    }

    final alreadyEnabled = prefs.getBool('neso_biometric_enabled') ?? false;
    if (alreadyEnabled) {
      if (cleanPass.isNotEmpty) {
        await prefs.setString('neso_cached_pass', cleanPass);
      }
      return;
    }

    final supported = await _biometricService.isDeviceSupported();
    if (!supported || !context.mounted) return;

    final activate = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: NesoColors.surface,
        title: const Text(
          'Vincular Biometría',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          '¿Quieres activar tu huella o biometría para entrar más rápido la próxima vez?',
          style: TextStyle(color: NesoColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No, gracias', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: NesoColors.primary),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Activar',
              style:
                  TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (activate == true && context.mounted) {
      final authenticated = await _biometricService.authenticateUser();
      if (authenticated) {
        if (cleanPass.isNotEmpty) {
          await SessionService.enableBiometricsWithPassword(cleanPass);
        } else {
          await prefs.setBool('neso_biometric_enabled', true);
        }
      }
    }
  }
}
