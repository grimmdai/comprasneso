import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/services/biometric_service.dart';
import 'widgets/gaming_account_card.dart';
import 'widgets/add_gaming_account_bottom_sheet.dart';

class GamingAccountsScreen extends StatefulWidget {
  const GamingAccountsScreen({super.key});

  @override
  State<GamingAccountsScreen> createState() => _GamingAccountsScreenState();
}

class _GamingAccountsScreenState extends State<GamingAccountsScreen> {
  final BiometricService _biometricService = BiometricService();
  bool _isAuthenticated = false;
  bool _isLoadingBiometric = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkBiometricsAndAuthenticate();
    });
  }

  Future<void> _checkBiometricsAndAuthenticate() async {
    bool supported = await _biometricService.isDeviceSupported();
    if (!supported) {
      if (mounted) {
        setState(() {
          _isAuthenticated = true;
          _isLoadingBiometric = false;
        });
      }
      return;
    }

    bool success = await _biometricService.authenticateUser();
    if (mounted) {
      setState(() {
        _isAuthenticated = success;
        _isLoadingBiometric = false;
      });
    }
  }

  void _showAddModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: NesoColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => const AddGamingAccountBottomSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: NesoColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: NesoColors.primary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Cuentas de Videojuegos',
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: _isLoadingBiometric
          ? const Center(child: CircularProgressIndicator(color: NesoColors.primary))
          : !_isAuthenticated
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.lock_rounded, color: NesoColors.primary, size: 64),
                        const SizedBox(height: 16),
                        const Text(
                          'Autenticación Requerida',
                          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Debes autenticarte con tu huella o rostro para ver tus credenciales.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: NesoColors.textMuted, fontSize: 13),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: NesoColors.primary,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: const Icon(Icons.fingerprint_rounded),
                          label: const Text('Intentar de nuevo', style: TextStyle(fontWeight: FontWeight.bold)),
                          onPressed: _checkBiometricsAndAuthenticate,
                        ),
                      ],
                    ),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        onTap: _showAddModal,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: NesoColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: NesoColors.primary.withOpacity(0.4), width: 1.2),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_circle_outline_rounded, color: NesoColors.primary, size: 22),
                              SizedBox(width: 10),
                              Text(
                                'Añadir nueva cuenta o UID',
                                style: TextStyle(color: NesoColors.primary, fontSize: 14, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Tus cuentas guardadas',
                        style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: StreamBuilder<QuerySnapshot>(
                          stream: user != null
                              ? FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(user.uid)
                                  .collection('gaming_accounts')
                                  .orderBy('createdAt', descending: true)
                                  .snapshots()
                              : const Stream.empty(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator(color: NesoColors.primary));
                            }

                            final docs = snapshot.hasData ? snapshot.data!.docs : [];

                            if (docs.isEmpty) {
                              return Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.sports_esports_outlined, color: NesoColors.textMuted.withOpacity(0.5), size: 48),
                                    const SizedBox(height: 10),
                                    const Text(
                                      'No tienes cuentas registradas',
                                      style: TextStyle(color: NesoColors.textMuted, fontSize: 13, fontStyle: FontStyle.italic),
                                    ),
                                  ],
                                ),
                              );
                            }

                            return ListView.builder(
                              itemCount: docs.length,
                              itemBuilder: (context, index) {
                                final data = docs[index].data();
                                final docId = docs[index].id;
                                final game = data['game'] ?? 'Juego';
                                final identifier = data['identifier'] ?? '';
                                final nickname = data['nickname'] ?? '';
                                final bool requiresAuth = data['requiresAuth'] ?? false;

                                return GamingAccountCard(
                                  game: game,
                                  identifier: identifier,
                                  nickname: nickname,
                                  requiresAuth: requiresAuth,
                                  onDelete: () async {
                                    if (user != null) {
                                      await FirebaseFirestore.instance
                                          .collection('users')
                                          .doc(user.uid)
                                          .collection('gaming_accounts')
                                          .doc(docId)
                                          .delete();
                                    }
                                  },
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}
