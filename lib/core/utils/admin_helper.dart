import 'package:firebase_auth/firebase_auth.dart';

class AdminHelper {
  // Correo autorizado y exclusivo de administración
  static const String adminEmail = 'clientesneso@gmail.com';

  /// Valida si un correo específico corresponde al administrador
  static bool isAdmin(String? email) {
    if (email == null) return false;
    return email.trim().toLowerCase() == adminEmail;
  }

  /// Valida si el usuario actualmente autenticado es el administrador
  static bool isCurrentAdmin() {
    final user = FirebaseAuth.instance.currentUser;
    return isAdmin(user?.email);
  }
}
