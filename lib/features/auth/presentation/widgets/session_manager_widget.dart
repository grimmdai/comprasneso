import 'dart:async';
import 'package:flutter/material.dart';
import 'package:comprasneso/features/auth/presentation/login_screen.dart';

class SessionManagerWidget extends StatefulWidget {
  final Widget child;
  const SessionManagerWidget({super.key, required this.child});

  @override
  State<SessionManagerWidget> createState() => _SessionManagerWidgetState();
}

class _SessionManagerWidgetState extends State<SessionManagerWidget>
    with WidgetsBindingObserver {
  Timer? _inactivityTimer;

  // Tiempo límite de inactividad: 10 Minutos
  static const Duration _inactivityTimeout = Duration(minutes: 10);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _resetInactivityTimer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _inactivityTimer?.cancel();
    super.dispose();
  }

  // Reiniciar el temporizador cada vez que el usuario interactúa con la pantalla
  void _resetInactivityTimer() {
    _inactivityTimer?.cancel();
    _inactivityTimer = Timer(_inactivityTimeout, _handleSessionTimeout);
  }

  // Ejecutar el cierre de sesión al agotar el tiempo
  void _handleSessionTimeout() {
    if (!mounted) return;
    _redirectToQuickLogin('Sesión cerrada por inactividad (10 min).');
  }

  // Escuchar el estado de la aplicación en el sistema (Foreground / Background / Detached)
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    // Cuando la app es enviada al fondo o cerrada de las pestañas recientes (Detached / Paused)
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      _redirectToQuickLogin(null);
    }
  }

  void _redirectToQuickLogin(String? message) {
    _inactivityTimer?.cancel();
    
    // Obtenemos el contexto global para realizar la navegación limpia
    final navigator = Navigator.of(context, rootNavigator: true);
    
    if (navigator.canPop() || true) {
      if (message != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 3),
          ),
        );
      }

      navigator.pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Listener de gestos globales para capturar cualquier toque o desplazamiento
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _resetInactivityTimer(),
      onPointerMove: (_) => _resetInactivityTimer(),
      child: widget.child,
    );
  }
}
