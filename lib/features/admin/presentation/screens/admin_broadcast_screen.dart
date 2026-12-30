import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:comprasneso/core/constants/app_colors.dart';

class AdminBroadcastScreen extends StatefulWidget {
  const AdminBroadcastScreen({super.key});

  @override
  State<AdminBroadcastScreen> createState() => _AdminBroadcastScreenState();
}

class _AdminBroadcastScreenState extends State<AdminBroadcastScreen> {
  static const String _dispatchUrl =
      'https://neso-dispatcher.onrender.com/dispatch-push';

  final _formKey = GlobalKey<FormState>();
  final _recipientController = TextEditingController(text: '@todos');
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _recipientController.dispose();
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _triggerWorkflowViaRender() async {
    try {
      final resp = await http
          .post(Uri.parse(_dispatchUrl))
          .timeout(const Duration(seconds: 25));
      if (resp.statusCode != 204 && resp.statusCode != 200) {
        debugPrint('Render dispatch ${resp.statusCode}: ${resp.body}');
      }
    } catch (e) {
      debugPrint('Error llamando a Render: $e');
    }
  }

  Future<void> _sendBroadcast() async {
    if (!_formKey.currentState!.validate() || _sending) return;
    setState(() => _sending = true);

    try {
      final recipient = _recipientController.text.trim();
      final title = _titleController.text.trim();
      final message = _messageController.text.trim();
      final adminUid = FirebaseAuth.instance.currentUser?.uid ?? 'admin';

      await FirebaseFirestore.instance
          .collection('broadcast_notifications')
          .add({
        'recipient': recipient,
        'title': title,
        'message': message,
        'sent': false,
        'delivered': false,
        'createdBy': adminUid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await _triggerWorkflowViaRender();

      if (!mounted) return;
      _titleController.clear();
      _messageController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Notificación en cola y disparo enviado a GitHub Actions.',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al encolar notificación: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NesoColors.background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'DIFUSIÓN PUSH · NESO',
                  style: TextStyle(
                    color: NesoColors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Broadcast de Notificaciones',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: NesoColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF2A2A2A)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Destinatario',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _recipientController,
                        style: const TextStyle(color: Colors.white),
                        decoration: _inputDecoration(
                          hint: '@todos, UID o correo electrónico',
                          icon: Icons.person_search_rounded,
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Indica @todos, UID o correo'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Título',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _titleController,
                        style: const TextStyle(color: Colors.white),
                        decoration: _inputDecoration(
                          hint: 'Ej: ¡Nueva promo en Compras NESO!',
                          icon: Icons.title_rounded,
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Escribe un título'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Mensaje',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _messageController,
                        maxLines: 4,
                        style: const TextStyle(color: Colors.white),
                        decoration: _inputDecoration(
                          hint: 'Escribe el cuerpo de la notificación...',
                          icon: Icons.message_rounded,
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Escribe un mensaje'
                            : null,
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton.icon(
                          onPressed: _sending ? null : _sendBroadcast,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: NesoColors.primary,
                            foregroundColor: Colors.black,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: _sending
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.black,
                                  ),
                                )
                              : const Icon(Icons.campaign_rounded),
                          label: Text(
                            _sending ? 'Enviando...' : 'Enviar Notificación',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: NesoColors.textMuted, fontSize: 12.5),
      prefixIcon: Icon(icon, color: NesoColors.primary, size: 20),
      filled: true,
      fillColor: const Color(0xFF151515),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF2A2A2A)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF2A2A2A)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: NesoColors.primary),
      ),
    );
  }
}
