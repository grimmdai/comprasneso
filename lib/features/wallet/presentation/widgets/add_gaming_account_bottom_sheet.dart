import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:url_launcher/url_launcher.dart';

class AddGamingAccountBottomSheet extends StatefulWidget {
  final String? initialGame;

  const AddGamingAccountBottomSheet({
    super.key,
    this.initialGame,
  });

  @override
  State<AddGamingAccountBottomSheet> createState() =>
      _AddGamingAccountBottomSheetState();
}

class _AddGamingAccountBottomSheetState
    extends State<AddGamingAccountBottomSheet> {
  static const List<String> _games = [
    'Free Fire',
    'Call of Duty: Mobile',
    'Roblox',
    'Blood Strike',
    'Steam',
  ];

  late String selectedGame;
  final TextEditingController identifierController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController nicknameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    selectedGame = _resolveInitialGame(widget.initialGame);
  }

  @override
  void dispose() {
    identifierController.dispose();
    passwordController.dispose();
    emailController.dispose();
    nicknameController.dispose();
    super.dispose();
  }

  String _normalizeKey(String value) {
    return value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  String _resolveInitialGame(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'Free Fire';
    final targetKey = _normalizeKey(raw);
    for (final game in _games) {
      if (_normalizeKey(game) == targetKey) return game;
    }
    return 'Free Fire';
  }

  bool requiresPassword(String game) =>
      game == 'Call of Duty: Mobile' || game == 'Roblox';
  bool isSteam(String game) => game == 'Steam';

  Future<void> _openTutorialVideo() async {
    final Uri url = Uri.parse('https://youtu.be/eLNktx7fzLw');
    try {
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        debugPrint('No se pudo abrir el enlace del tutorial');
      }
    } catch (e) {
      debugPrint('Error al abrir el enlace: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isCodMobile = selectedGame == 'Call of Duty: Mobile';
    final bool isSteamGame = selectedGame == 'Steam';

    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Añadir Cuenta de Videojuego',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Icon(Icons.sports_esports_rounded, color: NesoColors.primary),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Selecciona el Juego / Plataforma',
              style: TextStyle(color: NesoColors.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF2A2A2A),
                borderRadius: BorderRadius.circular(10),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: selectedGame,
                  dropdownColor: NesoColors.surface,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  isExpanded: true,
                  items: _games
                      .map(
                        (game) => DropdownMenuItem(
                          value: game,
                          child: Text(game),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => selectedGame = value);
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (isCodMobile) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: NesoColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: NesoColors.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: NesoColors.primary,
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Requisito Exclusivo para CoD Mobile',
                          style: TextStyle(
                            color: NesoColors.primary,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Por seguridad y rapidez, solo aceptamos cuentas vinculadas con Activision. No requerimos acceso a Facebook, Google, Line, Apple ID (evitando códigos de verificación o 2FA).',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11.5,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 10),
                    InkWell(
                      onTap: _openTutorialVideo,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E1E1E),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF333333)),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.play_circle_fill_rounded,
                              color: Colors.redAccent,
                              size: 28,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '¿Cómo vincular tu cuenta a Activision?',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Ver video tutorial en YouTube',
                                    style: TextStyle(
                                      color: NesoColors.textMuted,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.open_in_new_rounded,
                              color: NesoColors.textMuted,
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (isSteamGame) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blueAccent.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.blueAccent.withValues(alpha: 0.3),
                  ),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: Colors.blueAccent,
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Aviso Importante sobre Envíos Steam',
                          style: TextStyle(
                            color: Colors.blueAccent,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6),
                    Text(
                      'El tiempo de acreditación y procesamiento de su pedido en Steam está sujeto a la inmediatez con la que el usuario acepte la solicitud de amistad enviada por nuestra cuenta oficial de entregas (Grimmdai). Asegúrese de aceptar la solicitud para agilizar su entrega.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11.5,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            TextField(
              controller: nicknameController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Alias o Nombre de perfil (Opcional)',
                labelStyle: const TextStyle(
                  color: NesoColors.textMuted,
                  fontSize: 13,
                ),
                filled: true,
                fillColor: const Color(0xFF2A2A2A),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: identifierController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: isSteamGame
                    ? 'Código de amigo de Steam'
                    : requiresPassword(selectedGame)
                        ? 'Usuario / Correo de Activision'
                        : 'UID / ID de Jugador',
                labelStyle: const TextStyle(
                  color: NesoColors.textMuted,
                  fontSize: 13,
                ),
                filled: true,
                fillColor: const Color(0xFF2A2A2A),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            if (isSteamGame) ...[
              const SizedBox(height: 14),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Correo electrónico asociado a Steam',
                  labelStyle: const TextStyle(
                    color: NesoColors.textMuted,
                    fontSize: 13,
                  ),
                  filled: true,
                  fillColor: const Color(0xFF2A2A2A),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
            if (requiresPassword(selectedGame)) ...[
              const SizedBox(height: 14),
              TextField(
                controller: passwordController,
                obscureText: true,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Contraseña de la cuenta',
                  labelStyle: const TextStyle(
                    color: NesoColors.textMuted,
                    fontSize: 13,
                  ),
                  filled: true,
                  fillColor: const Color(0xFF2A2A2A),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: NesoColors.primary,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () async {
                  if (identifierController.text.trim().isEmpty) return;
                  if (requiresPassword(selectedGame) &&
                      passwordController.text.trim().isEmpty) {
                    return;
                  }
                  if (isSteamGame && emailController.text.trim().isEmpty) {
                    return;
                  }

                  final accountPayload = <String, dynamic>{
                    'game': selectedGame,
                    'nickname': nicknameController.text.trim(),
                    'identifier': identifierController.text.trim(),
                    'email': isSteamGame ? emailController.text.trim() : null,
                    'password': requiresPassword(selectedGame)
                        ? passwordController.text.trim()
                        : null,
                    'requiresAuth': requiresPassword(selectedGame),
                  };

                  final user = FirebaseAuth.instance.currentUser;
                  if (user != null) {
                    await FirebaseFirestore.instance
                        .collection('users')
                        .doc(user.uid)
                        .collection('gaming_accounts')
                        .add({
                      ...accountPayload,
                      'createdAt': FieldValue.serverTimestamp(),
                    });
                  }

                  if (context.mounted) {
                    Navigator.pop(context, accountPayload);
                  }
                },
                child: const Text(
                  'Guardar Cuenta',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
