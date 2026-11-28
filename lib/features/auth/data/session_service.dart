import 'package:shared_preferences/shared_preferences.dart';

typedef SessionMap = Map<String, dynamic>;

class SessionService {
  static const String _keyIsLoggedIn = 'is_logged_in';
  static const String _keyUserName = 'user_name';
  static const String _keyUserEmail = 'user_email';
  static const String _keyAuthEmail = 'auth_email';
  static const String _keyUserProfilePic = 'user_profile_pic';
  static const String _keyCachedPass = 'neso_cached_pass';
  static const String _keyBiometricEnabled = 'neso_biometric_enabled';

  static Future<void> saveSession({
    required String name,
    required String email,
    String? authEmail,
    String? profilePicUrl,
    String? password,
    bool? biometricEnabled,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsLoggedIn, true);
    await prefs.setString(_keyUserName, name.trim());
    await prefs.setString(_keyUserEmail, email.trim());

    if (authEmail != null && authEmail.trim().isNotEmpty) {
      await prefs.setString(_keyAuthEmail, authEmail.trim().toLowerCase());
    } else if (email.contains('@')) {
      await prefs.setString(_keyAuthEmail, email.trim().toLowerCase());
    }

    if (profilePicUrl != null) {
      await prefs.setString(_keyUserProfilePic, profilePicUrl);
    }

    if (password != null && password.isNotEmpty) {
      await prefs.setString(_keyCachedPass, password);
    }

    if (biometricEnabled != null) {
      await prefs.setBool(_keyBiometricEnabled, biometricEnabled);
    }
  }

  static Future<SessionMap?> getSavedSession() async {
    final prefs = await SharedPreferences.getInstance();
    final isLoggedIn = prefs.getBool(_keyIsLoggedIn) ?? false;
    if (!isLoggedIn) return null;

    return {
      'name': prefs.getString(_keyUserName) ?? 'Usuario NESO',
      'email': prefs.getString(_keyUserEmail) ?? '',
      'authEmail': prefs.getString(_keyAuthEmail) ?? '',
      'photoUrl': prefs.getString(_keyUserProfilePic),
      'cachedPass': prefs.getString(_keyCachedPass) ?? '',
      'biometricEnabled': prefs.getBool(_keyBiometricEnabled) ?? false,
    };
  }

  static Future<void> enableBiometricsWithPassword(String password) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCachedPass, password);
    await prefs.setBool(_keyBiometricEnabled, true);
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
