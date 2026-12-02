import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

class BiometricService {
  final LocalAuthentication _auth = LocalAuthentication();

  Future<bool> isDeviceSupported() async {
    if (kIsWeb) return true;
    try {
      return await _auth.isDeviceSupported() || await _auth.canCheckBiometrics;
    } catch (e) {
      debugPrint('Error verificando soporte biométrico/dispositivo: $e');
      return false;
    }
  }

  Future<bool> authenticateUser() async {
    if (kIsWeb) return true;
    try {
      return await _auth.authenticate(
        localizedReason:
            'Autentícate con biometría o clave del dispositivo para acceder a tu cuenta NESO',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
          useErrorDialogs: true,
        ),
      );
    } on PlatformException catch (e) {
      debugPrint('Error PlatformException autenticación: ${e.code} - ${e.message}');
      return false;
    } catch (e) {
      debugPrint('Error general de autenticación: $e');
      return false;
    }
  }
}
