import 'package:shared_preferences/shared_preferences.dart';

class SessionService {
  static const String _keyIsLoggedIn = 'is_logged_in';
  static const String _keyUserName = 'user_name';
  static const String _keyUserEmail = 'user_email';
  static const String _keyUserProfilePic = 'user_profile_pic';

  // Guardar datos tras un login/registro exitoso
  static Future<void> saveSession({
    required String name,
    required String email,
    String? profilePicUrl,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsLoggedIn, true);
    await prefs.setString(_keyUserName, name);
    await prefs.setString(_keyUserEmail, email);
    if (profilePicUrl != null) {
      await prefs.setString(_keyUserProfilePic, profilePicUrl);
    }
  }

  // Obtener datos de la sesión guardada
  static Future<Map<String, dynamic>?> getSavedSession() async {
    final prefs = await SharedPreferences.getInstance();
    final isLoggedIn = prefs.getBool(_keyIsLoggedIn) ?? false;

    if (!isLoggedIn) return null;

    return {
      'name': prefs.getString(_keyUserName) ?? 'Usuario',
      'email': prefs.getString(_keyUserEmail) ?? '',
      'photoUrl': prefs.getString(_keyUserProfilePic),
    };
  }

  // Cerrar sesión
  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
