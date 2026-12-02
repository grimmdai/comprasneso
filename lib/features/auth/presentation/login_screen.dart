import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/features/auth/data/auth_service.dart';
import 'package:comprasneso/features/auth/data/session_service.dart';
import 'package:comprasneso/features/auth/data/auth_navigator_helper.dart';
import 'package:comprasneso/features/auth/data/biometric_prompt_helper.dart';
import 'phone_login_screen.dart';
import 'email_login_screen.dart';
import 'set_password_screen.dart';
import 'widgets/social_login_button.dart';
import 'widgets/quick_login_widget.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  Map<String, dynamic>? _savedUserSession;
  bool _checkingSession = true;

  @override
  void initState() {
    super.initState();
    _checkExistingSession();
  }

  Future<void> _checkExistingSession() async {
    final user = FirebaseAuth.instance.currentUser;
    final savedSession = await SessionService.getSavedSession();

    String name = 'Usuario NESO';
    String email = 'Usuario Registrado';
    String authEmail = '';
    String? photoUrl;

    if (savedSession != null) {
      name = savedSession['name'] ?? name;
      email = savedSession['email'] ?? email;
      authEmail = savedSession['authEmail'] ?? '';
      photoUrl = savedSession['photoUrl'];
    } else if (user != null) {
      name = user.displayName ?? name;
      email = user.email ?? user.phoneNumber ?? email;
      authEmail = user.email ?? '';
      photoUrl = user.photoURL;
    }

    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        if (doc.exists) {
          final data = doc.data();
          if (data != null) {
            final firstName = (data['firstName'] ?? '').toString().trim();
            final firstLastName =
                (data['firstLastName'] ?? '').toString().trim();
            if (firstName.isNotEmpty) {
              name =
                  firstLastName.isNotEmpty ? '$firstName $firstLastName' : firstName;
            }
            if ((data['authEmail'] ?? '').toString().trim().isNotEmpty) {
              authEmail = data['authEmail'].toString().trim();
            } else if ((data['email'] ?? '').toString().contains('@')) {
              authEmail = data['email'].toString().trim();
            }
            if (data['photoUrl'] != null &&
                data['photoUrl'].toString().isNotEmpty) {
              photoUrl = data['photoUrl'];
            }
          }
        }
      } catch (_) {}
    } else if (savedSession != null &&
        (savedSession['authEmail'] ?? '').toString().isNotEmpty) {
      try {
        final query = await FirebaseFirestore.instance
            .collection('users')
            .where('authEmail', isEqualTo: savedSession['authEmail'])
            .limit(1)
            .get();
        if (query.docs.isNotEmpty) {
          final data = query.docs.first.data();
          final firstName = (data['firstName'] ?? '').toString().trim();
          final firstLastName =
              (data['firstLastName'] ?? '').toString().trim();
          if (firstName.isNotEmpty) {
            name =
                firstLastName.isNotEmpty ? '$firstName $firstLastName' : firstName;
          }
          if (data['photoUrl'] != null &&
              data['photoUrl'].toString().isNotEmpty) {
            photoUrl = data['photoUrl'];
          }
        }
      } catch (_) {}
    }

    if (mounted) {
      if (savedSession != null || user != null) {
        setState(() {
          _savedUserSession = {
            'name': name,
            'email': email,
            'authEmail': authEmail.isNotEmpty
                ? authEmail
                : (email.contains('@') ? email : ''),
            'photoUrl': photoUrl,
          };
          _checkingSession = false;
        });
      } else {
        setState(() {
          _savedUserSession = null;
          _checkingSession = false;
        });
      }
    }
  }

  void _clearAndSwitchAccount() async {
    await FirebaseAuth.instance.signOut();
    await SessionService.clearSession();
    setState(() {
      _savedUserSession = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingSession) {
      return const Scaffold(
        backgroundColor: NesoColors.background,
        body: Center(
          child: CircularProgressIndicator(color: NesoColors.primary),
        ),
      );
    }

    return Scaffold(
      backgroundColor: NesoColors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.35,
              child: Image.asset(
                'assets/images/login_background.png',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: NesoColors.background,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.6),
                    Colors.black.withOpacity(0.85),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: _savedUserSession != null
                  ? QuickLoginWidget(
                      userName: _savedUserSession!['name'],
                      userEmail: _savedUserSession!['email'],
                      authEmail: _savedUserSession!['authEmail'],
                      photoUrl: _savedUserSession!['photoUrl'],
                      onSwitchAccount: _clearAndSwitchAccount,
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Spacer(flex: 2),
                        Image.asset(
                          'assets/images/white_font_splash_screen.png',
                          width: 170,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Tu tecnología y servicios en un solo lugar',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: NesoColors.textMuted,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Spacer(flex: 3),
                        SocialLoginButton(
                          icon: Icons.g_mobiledata_rounded,
                          iconColor: Colors.redAccent,
                          text: 'Continuar con Google',
                          onPressed: () async {
                            final authService = AuthService();
                            try {
                              final user = await authService.signInWithGoogle();
                              if (user != null && context.mounted) {
                                final hasPassword = user.providerData.any(
                                  (p) => p.providerId == 'password',
                                );
                                if (!hasPassword) {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => SetPasswordScreen(
                                        verifiedEmail: user.email,
                                        isGoogleSignIn: true,
                                      ),
                                    ),
                                  );
                                  return;
                                }

                                await BiometricPromptHelper.promptAfterLogin(
                                  context,
                                  name: user.displayName ?? 'Usuario NESO',
                                  email: user.email ?? '',
                                  authEmail: user.email,
                                  photoUrl: user.photoURL,
                                  isGoogleAccount: true,
                                );

                                if (!context.mounted) return;
                                await AuthNavigatorHelper.checkProfileAndNavigate(
                                  context,
                                  user.uid,
                                  userName: user.displayName,
                                  email: user.email,
                                  photoUrl: user.photoURL,
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content: Text(
                                          'Error al conectar con Google: $e')),
                                );
                              }
                            }
                          },
                        ),
                        const SizedBox(height: 14),
                        SocialLoginButton(
                          icon: Icons.phone_android_rounded,
                          iconColor: NesoColors.primary,
                          text: 'Continuar con Teléfono',
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const PhoneLoginScreen(),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 14),
                        SocialLoginButton(
                          icon: Icons.email_outlined,
                          iconColor: Colors.blueAccent,
                          text: 'Continuar con Correo',
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const EmailLoginScreen(),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'Al continuar, aceptas los Términos y Condiciones y la Política de Privacidad de NESO.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 11,
                          ),
                        ),
                        const Spacer(flex: 1),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
