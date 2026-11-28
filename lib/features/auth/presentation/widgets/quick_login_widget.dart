import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'; // <-- Necesario para detectar kIsWeb
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart'; // <-- Necesario para la caché de contraseña
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/features/auth/data/auth_navigator_helper.dart';
import 'package:comprasneso/core/services/biometric_service.dart';

class QuickLoginWidget extends StatefulWidget {
  final String userName;
  final String userEmail;
  final String? photoUrl;
  final VoidCallback onSwitchAccount;

  const QuickLoginWidget({
    super.key,
    required this.userName,
    required this.userEmail,
    this.photoUrl,
    required this.onSwitchAccount,
  });

  @override
  State<QuickLoginWidget> createState() => _QuickLoginWidgetState();
}

class _QuickLoginWidgetState extends State<QuickLoginWidget> {
  final TextEditingController _passwordController = TextEditingController();
  final BiometricService _biometricService = BiometricService();
  bool _obscureText = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  /// Decodificador para soportar Base64 y URLs en el avatar del Quick Login
  ImageProvider? _getAvatarImage(String? url) {
    if (url == null || url.isEmpty) return null;
    if (url.startsWith('data:image')) {
      try {
        final base64String = url.contains(',') ? url.split(',').last : url;
        return MemoryImage(base64Decode(base64String));
      } catch (_) {
        return null;
      }
    }
    return NetworkImage(url);
  }

  void _loginWithPassword() async {
    if (_passwordController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, ingresa tu contraseña.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. Reautenticamos en Firebase Auth con el correo guardado y la contraseña ingresada
      UserCredential userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: widget.userEmail.trim(),
        password: _passwordController.text.trim(),
      );

      // 2. Guardamos la contraseña en SharedPreferences para que la biometría pueda autenticar en Firebase
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('neso_cached_pass', _passwordController.text.trim());

      final user = userCredential.user;
      if (user != null && mounted) {
        await user.reload();
        final refreshedUser = FirebaseAuth.instance.currentUser;

        setState(() => _isLoading = false);
        await AuthNavigatorHelper.checkProfileAndNavigate(
          context,
          refreshedUser?.uid ?? user.uid,
          userName: widget.userName,
          email: widget.userEmail,
          photoUrl: widget.photoUrl,
        );
      } else {
        if (mounted) {
          setState(() => _isLoading = false);
          widget.onSwitchAccount();
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Contraseña incorrecta. Inténtalo de nuevo.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void _loginWithBiometrics() async {
    // Si estamos probando en entorno web (FlutLab), simulamos la biometría
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Simulando autenticación biométrica en Web...'),
          backgroundColor: NesoColors.primary,
        ),
      );

      Future.delayed(const Duration(milliseconds: 1000), () async {
        if (!mounted) return;
        await _executeBiometricLoginSequence();
      });
      return;
    }

    // Entorno móvil real (Android / iOS): Usamos el BiometricService
    final bool canCheck = await _biometricService.isDeviceSupported();
    if (!canCheck) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('La biometría no está disponible en este dispositivo.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
      return;
    }

    final bool isAuthenticated = await _biometricService.authenticateUser();

    if (isAuthenticated && mounted) {
      await _executeBiometricLoginSequence();
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Autenticación biométrica cancelada o fallida.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  /// Secuencia común para iniciar sesión usando la contraseña en caché tras pasar la biometría
  Future<void> _executeBiometricLoginSequence() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedPass = prefs.getString('neso_cached_pass');

      if (cachedPass != null && cachedPass.isNotEmpty) {
        // Iniciamos sesión en Firebase Auth automáticamente usando la contraseña almacenada
        UserCredential userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: widget.userEmail.trim(),
          password: cachedPass,
        );

        final user = userCredential.user;
        if (user != null && mounted) {
          await user.reload();
          await AuthNavigatorHelper.checkProfileAndNavigate(
            context,
            user.uid,
            userName: widget.userName,
            email: widget.userEmail,
            photoUrl: widget.photoUrl,
          );
          return;
        }
      }

      // Si es la primera vez tras un reinicio y no hay contraseña en caché, pedimos ingresarla manualmente una vez
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Por favor, ingresa tu contraseña una vez para sincronizar la biometría.'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al reautenticar. Ingresa tu contraseña manualmente.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Spacer(flex: 2),
        Text(
          '¡Bienvenido de vuelta!',
          style: TextStyle(
            color: Colors.white.withOpacity(0.8),
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          widget.userName,
          style: const TextStyle(
            color: NesoColors.primary,
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
        const Spacer(flex: 1),
        Container(
          width: 110,
          height: 110,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: NesoColors.primary, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: NesoColors.primary.withOpacity(0.25),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: CircleAvatar(
            backgroundColor: NesoColors.surface,
            backgroundImage: _getAvatarImage(widget.photoUrl),
            child: widget.photoUrl == null || widget.photoUrl!.isEmpty
                ? Text(
                    widget.userName.isNotEmpty ? widget.userName[0].toUpperCase() : 'N',
                    style: const TextStyle(color: Colors.white, fontSize: 42, fontWeight: FontWeight.bold),
                  )
                : null,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          widget.userEmail,
          style: const TextStyle(
            color: NesoColors.textMuted,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const Spacer(flex: 2),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _passwordController,
                obscureText: _obscureText,
                style: const TextStyle(color: Colors.white, fontSize: 15),
                decoration: InputDecoration(
                  hintText: 'Ingresa tu contraseña',
                  hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
                  filled: true,
                  fillColor: NesoColors.surface,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFF333333)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: NesoColors.primary, width: 1.2),
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureText ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                      color: Colors.grey,
                    ),
                    onPressed: () => setState(() => _obscureText = !_obscureText),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            InkWell(
              onTap: _loginWithBiometrics,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: NesoColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: NesoColors.primary, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: NesoColors.primary.withOpacity(0.15),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.fingerprint_rounded,
                  color: NesoColors.primary,
                  size: 32,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: NesoColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: _isLoading ? null : _loginWithPassword,
            child: _isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2.5),
                  )
                : const Text(
                    'Ingresar',
                    style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
          ),
        ),
        const Spacer(flex: 1),
        TextButton(
          onPressed: widget.onSwitchAccount,
          child: const Text(
            '¿No eres tú? Ingresar con otra cuenta',
            style: TextStyle(color: NesoColors.textMuted, fontSize: 13, decoration: TextDecoration.underline),
          ),
        ),
        const Spacer(flex: 1),
      ],
    );
  }
}
