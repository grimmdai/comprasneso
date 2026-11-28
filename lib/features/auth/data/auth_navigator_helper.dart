import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:comprasneso/features/home/presentation/main_screen.dart';
import 'package:comprasneso/features/auth/presentation/registration_screen.dart';
import 'package:comprasneso/core/utils/admin_helper.dart';
import 'package:comprasneso/features/admin/presentation/admin_dashboard_screen.dart';
import 'session_service.dart';

class AuthNavigatorHelper {
  static Future<void> checkProfileAndNavigate(
    BuildContext context,
    String uid, {
    String? userName,
    String? email,
    String? photoUrl,
  }) async {
    try {
      String? targetEmail = email ?? FirebaseAuth.instance.currentUser?.email;

      if ((targetEmail != null && AdminHelper.isAdmin(targetEmail)) ||
          AdminHelper.isCurrentAdmin()) {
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

          final firstName = (data?['firstName'] ?? '').toString().trim();
          final firstLastName =
              (data?['firstLastName'] ?? '').toString().trim();
          final resolvedName = (userName != null && userName.trim().isNotEmpty)
              ? userName.trim()
              : (firstName.isNotEmpty
                  ? (firstLastName.isNotEmpty
                      ? '$firstName $firstLastName'
                      : firstName)
                  : 'Usuario NESO');

          final firestoreEmail = (data?['email'] ?? '').toString().trim();
          final firestoreAuthEmail =
              (data?['authEmail'] ?? '').toString().trim();
          final firestoreWhatsapp = (data?['whatsapp'] ?? '').toString().trim();
          final currentUserEmail =
              (FirebaseAuth.instance.currentUser?.email ?? '').trim();

          final displayContact = (email != null && email.trim().isNotEmpty)
              ? email.trim()
              : (firestoreEmail.isNotEmpty
                  ? firestoreEmail
                  : (firestoreWhatsapp.isNotEmpty
                      ? firestoreWhatsapp
                      : 'Usuario NESO'));

          final effectiveAuthEmail = firestoreAuthEmail.isNotEmpty
              ? firestoreAuthEmail
              : (currentUserEmail.isNotEmpty
                  ? currentUserEmail
                  : (firestoreEmail.contains('@') ? firestoreEmail : ''));

          await SessionService.saveSession(
            name: resolvedName,
            email: displayContact,
            authEmail: effectiveAuthEmail,
            profilePicUrl: photoUrl ?? data?['photoUrl']?.toString(),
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

          final firstName = (data['firstName'] ?? '').toString().trim();
          final firstLastName =
              (data['firstLastName'] ?? '').toString().trim();
          final realName = firstName.isNotEmpty
              ? (firstLastName.isNotEmpty
                  ? '$firstName $firstLastName'
                  : firstName)
              : 'Usuario NESO';

          final firestoreEmail = (data['email'] ?? '').toString().trim();
          final firestoreAuthEmail =
              (data['authEmail'] ?? '').toString().trim();
          final displayContact =
              firestoreEmail.isNotEmpty ? firestoreEmail : "+58$cleanPhone";
          final effectiveAuthEmail = firestoreAuthEmail.isNotEmpty
              ? firestoreAuthEmail
              : "58$cleanPhone@neso.local";

          await SessionService.saveSession(
            name: realName,
            email: displayContact,
            authEmail: effectiveAuthEmail,
            profilePicUrl: data['photoUrl']?.toString(),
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
