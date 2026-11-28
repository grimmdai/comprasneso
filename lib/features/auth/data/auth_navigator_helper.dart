import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:comprasneso/features/home/presentation/main_screen.dart';
import 'package:comprasneso/features/auth/presentation/registration_screen.dart';
import 'package:comprasneso/core/utils/admin_helper.dart';
import 'package:comprasneso/features/admin/presentation/admin_dashboard_screen.dart';
import 'session_service.dart';

class AuthNavigatorHelper {
  /// Verificación por UID (Correo / Google / Quick Login)
  static Future<void> checkProfileAndNavigate(
    BuildContext context, 
    String uid, {
    String? userName, 
    String? email, 
    String? photoUrl,
  }) async {
    try {
      // 🛡️ BLINDAJE DE ADMINISTRADOR DIRECTO
      String? targetEmail = email ?? FirebaseAuth.instance.currentUser?.email;
      
      // Verificamos tanto por el correo que viene en los parámetros como por el rol interno
      if ((targetEmail != null && AdminHelper.isAdmin(targetEmail)) || AdminHelper.isCurrentAdmin()) {
        if (context.mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => AdminDashboardScreen()),
            (route) => false,
          );
        }
        return;
      }

      final docSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get()
          .timeout(const Duration(seconds: 8));

      if (context.mounted) {
        if (docSnapshot.exists) {
          final data = docSnapshot.data();
          final bool isComplete = data?['isProfileComplete'] ?? false;

          final String realName = userName ?? "${data?['firstName'] ?? 'Usuario'} ${data?['firstLastName'] ?? ''}";
          final String realEmail = email ?? data?['email'] ?? data?['whatsapp'] ?? 'Usuario NESO';

          await SessionService.saveSession(
            name: realName,
            email: realEmail,
            profilePicUrl: photoUrl,
          );

          if (isComplete) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const MainScreen()),
              (route) => false,
            );
            return;
          }
        }

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const RegistrationScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const RegistrationScreen()),
          (route) => false,
        );
      }
    }
  }

  /// Verificación por número de teléfono
  static Future<void> checkProfileAndNavigateByPhone(
    BuildContext context, 
    String rawPhoneNumber,
  ) async {
    try {
      String cleanPhone = rawPhoneNumber.replaceAll(RegExp(r'\D'), '');

      if (cleanPhone.startsWith('58') && cleanPhone.length > 10) {
        cleanPhone = cleanPhone.substring(2);
      }
      if (cleanPhone.startsWith('0') && cleanPhone.length == 11) {
        cleanPhone = cleanPhone.substring(1);
      }

      List<String> phoneVariants = [
        cleanPhone,
        "0$cleanPhone",
        "+58$cleanPhone",
        "+58 $cleanPhone",
      ];

      final querySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('whatsapp', whereIn: phoneVariants)
          .limit(1)
          .get()
          .timeout(const Duration(seconds: 8));

      if (context.mounted) {
        if (querySnapshot.docs.isNotEmpty) {
          final doc = querySnapshot.docs.first;
          final data = doc.data();
          final bool isComplete = data['isProfileComplete'] ?? false;

          final String realName = "${data['firstName'] ?? 'Usuario'} ${data['firstLastName'] ?? ''}";
          final String realEmail = data['email'] ?? data['whatsapp'] ?? "+58$cleanPhone";

          await SessionService.saveSession(
            name: realName,
            email: realEmail,
          );

          if (isComplete) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const MainScreen()),
              (route) => false,
            );
            return;
          }
        }

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const RegistrationScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const RegistrationScreen()),
          (route) => false,
        );
      }
    }
  }
}
