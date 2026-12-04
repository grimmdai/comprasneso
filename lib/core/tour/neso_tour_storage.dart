import 'package:shared_preferences/shared_preferences.dart';

class NesoTourStorage {
  NesoTourStorage._();

  /// Incrementa este valor cuando lances una nueva versión mayor
  /// y quieras que el recorrido vuelva a mostrarse en el primer inicio de sesión.
  static const String currentTourVersion = '1.0.0';

  static String _seenKey(String uid) =>
      'neso_guided_tour_seen_${uid}_$currentTourVersion';

  static String _pendingAfterRegistrationKey(String uid) =>
      'neso_guided_tour_pending_reg_$uid';

  static Future<void> markEligibleAfterRegistration(String uid) async {
    if (uid.trim().isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_pendingAfterRegistrationKey(uid), true);
  }

  static Future<bool> shouldShowTour({
    required String? uid,
    required bool isAuthenticated,
    required bool isRegistrationCompleted,
  }) async {
    if (!isAuthenticated || !isRegistrationCompleted) return false;
    if (uid == null || uid.trim().isEmpty) return false;

    final prefs = await SharedPreferences.getInstance();
    final alreadySeen = prefs.getBool(_seenKey(uid)) ?? false;
    return !alreadySeen;
  }

  static Future<void> markTourCompleted(String uid) async {
    if (uid.trim().isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_seenKey(uid), true);
    await prefs.remove(_pendingAfterRegistrationKey(uid));
  }

  static Future<void> resetTourForUser(String uid) async {
    if (uid.trim().isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_seenKey(uid));
  }
}
