import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:comprasneso/features/home/presentation/main_screen.dart';
import 'package:comprasneso/features/auth/presentation/login_screen.dart';
import 'package:comprasneso/features/auth/presentation/registration_screen.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Mientras valida el estado de Firebase Auth
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: NesoColors.background,
            body: Center(
              child: CircularProgressIndicator(color: NesoColors.primary),
            ),
          );
        }

        // Si hay una sesión activa en Firebase Auth
        final user = snapshot.data;
        if (user != null) {
          // Consultamos directamente a Firestore si el usuario ya completó su registro
          return FutureBuilder<DocumentSnapshot>(
            future: FirebaseFirestore.instance.collection('users').doc(user.uid).get(),
            builder: (context, userSnapshot) {
              if (userSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  backgroundColor: NesoColors.background,
                  body: Center(
                    child: CircularProgressIndicator(color: NesoColors.primary),
                  ),
                );
              }

              if (userSnapshot.hasData && userSnapshot.data!.exists) {
                final data = userSnapshot.data!.data() as Map<String, dynamic>?;
                final isComplete = data?['isProfileComplete'] ?? false;

                if (isComplete) {
                  // ¡Perfil completo en Firestore! Directo a la Billetera
                  return const MainScreen();
                } else {
                  // Autenticado pero falta el formulario de registro
                  return const RegistrationScreen();
                }
              }

              // Si el documento no existe en Firestore, va al registro obligatorio
              return const RegistrationScreen();
            },
          );
        }

        // Si no hay sesión en Firebase Auth, muestra la pantalla de Login
        return const LoginScreen();
      },
    );
  }
}
