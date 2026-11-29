import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/features/auth/data/auth_service.dart';
import 'package:comprasneso/features/auth/data/auth_navigator_helper.dart';
import 'package:comprasneso/features/auth/data/biometric_prompt_helper.dart';
import 'package:comprasneso/core/services/email_service.dart';
import 'phone_otp_screen.dart';
import 'registration_screen.dart';

class EmailLoginScreen extends StatefulWidget {
  const EmailLoginScreen({super.key});

  @override
  State<EmailLoginScreen> createState() => _EmailLoginScreenState();
}

class _EmailLoginScreenState extends State<EmailLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final AuthService _authService = AuthService();

  bool _isLoading = false;
  bool _isRegisterMode = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submitAction() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      final emailInput = _emailController.text.trim();

      try {
        if (_isRegisterMode) {
          final random = Random();
          final otpCode = (100000 + random.nextInt(900000)).toString();

          final success = await EmailService.sendOtpEmail(
            clientEmail: emailInput,
            otpCode: otpCode,
            clientName: emailInput.split('@').first,
          );

          setState(() => _isLoading = false);

          if (success && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Código de verificación enviado a $emailInput'),
                backgroundColor: Colors.green,
              ),
            );

            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => PhoneOtpScreen(
                  verificationId: otpCode,
                  phoneNumber: emailInput,
                ),
              ),
            );
          } else if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                    'No se pudo enviar el correo de verificación. Inténtalo de nuevo.'),
                backgroundColor: Colors.redAccent,
              ),
            );
          }
        } else {
          final passwordInput = _passwordController.text.trim();
          User? user = await _authService.signInWithEmail(
            emailInput,
            passwordInput,
          );

          setState(() => _isLoading = false);

          if (user != null && mounted) {
            await BiometricPromptHelper.promptAfterLogin(
              context,
              name: user.displayName ?? emailInput.split('@').first,
              email: user.email ?? emailInput,
              authEmail: user.email ?? emailInput,
              photoUrl: user.photoURL,
              password: passwordInput,
            );

            if (!mounted) return;
            await AuthNavigatorHelper.checkProfileAndNavigate(
              context,
              user.uid,
              email: user.email,
              userName: user.displayName,
              photoUrl: user.photoURL,
            );
          }
        }
      } catch (e) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NesoColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: NesoColors.primary),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isRegisterMode ? 'Crear Cuenta NESO' : 'Acceso con Correo',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _isRegisterMode
                      ? 'Ingresa tu correo para enviarte un código de verificación.'
                      : 'Ingresa tus credenciales para acceder a tu cuenta.',
                  style:
                      const TextStyle(color: NesoColors.textMuted, fontSize: 14),
                ),
                const SizedBox(height: 32),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(color: Colors.white, fontSize: 15),
                  decoration: InputDecoration(
                    labelText: 'Correo electrónico',
                    labelStyle:
                        const TextStyle(color: Colors.grey, fontSize: 13),
                    filled: true,
                    fillColor: NesoColors.surface,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                            color: NesoColors.primary, width: 1.2)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Ingresa tu correo';
                    if (!v.contains('@') || !v.contains('.')) {
                      return 'Correo inválido';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                if (!_isRegisterMode) ...[
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    style: const TextStyle(color: Colors.white, fontSize: 15),
                    decoration: InputDecoration(
                      labelText: 'Contraseña',
                      labelStyle:
                          const TextStyle(color: Colors.grey, fontSize: 13),
                      filled: true,
                      fillColor: NesoColors.surface,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                              color: NesoColors.primary, width: 1.2)),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                          color: Colors.grey,
                        ),
                        onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                    validator: (v) {
                      if (!_isRegisterMode && (v == null || v.isEmpty)) {
                        return 'Ingresa tu contraseña';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 36),
                ] else ...[
                  const SizedBox(height: 20),
                ],
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: NesoColors.primary,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _isLoading ? null : _submitAction,
                    child: _isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                                color: Colors.black, strokeWidth: 2.5),
                          )
                        : Text(
                            _isRegisterMode
                                ? 'Enviar Código de Verificación'
                                : 'Iniciar Sesión',
                            style: const TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                                fontSize: 16),
                          ),
                  ),
                ),
                const SizedBox(height: 20),
                Center(
                  child: TextButton(
                    onPressed: () {
                      setState(() {
                        _isRegisterMode = !_isRegisterMode;
                      });
                    },
                    child: Text(
                      _isRegisterMode
                          ? '¿Ya tienes una cuenta? Inicia sesión'
                          : '¿No tienes cuenta? Regístrate aquí',
                      style: const TextStyle(
                          color: NesoColors.primary,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
