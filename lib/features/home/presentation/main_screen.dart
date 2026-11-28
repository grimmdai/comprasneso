import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/features/auth/data/session_service.dart';
import 'package:comprasneso/features/wallet/data/installment_lifecycle_service.dart';
import 'package:comprasneso/features/wallet/presentation/wallet_screen.dart';
import 'package:comprasneso/features/recharges/presentation/recharges_screen.dart';
import 'package:comprasneso/features/catalog/presentation/catalog_screen.dart';
import 'widgets/main_bottom_nav_widget.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  final PageController _pageController = PageController();

  String _userName = 'Usuario';
  String? _photoUrl;

  @override
  void initState() {
    super.initState();
    _loadHeaderUserData();
    _checkInstallmentsAndRescission();
  }

  Future<void> _checkInstallmentsAndRescission() async {
    final rescindedList =
        await InstallmentLifecycleService.evaluateUserInstallmentsAndRescission();
    if (!mounted || rescindedList.isEmpty) return;

    for (final item in rescindedList) {
      if (!mounted) break;
      final contractId = (item['contractId'] ?? '').toString();
      final productName = (item['productName'] ?? 'Contrato NESO').toString();

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: NesoColors.surface,
          title: const Row(
            children: [
              Icon(Icons.gavel_rounded, color: Colors.redAccent),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Contrato Rescindido',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ],
          ),
          content: Text(
            'Se ha superado la fecha de vencimiento y el plazo de 7 días de prórroga para el contrato de "$productName". '
            'En consecuencia, el contrato se considera rescindido por incumplimiento de pago de acuerdo con los términos y condiciones de NESO.',
            style: const TextStyle(color: NesoColors.textMuted, fontSize: 13),
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: NesoColors.primary,
                foregroundColor: Colors.black,
              ),
              onPressed: () async {
                await InstallmentLifecycleService.markRescissionAlertShown(contractId);
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Entendido', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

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

  Future<void> _loadHeaderUserData() async {
    String rawName = '';
    String? photo;
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (doc.exists) {
          final data = doc.data();
          final firstName = (data?['firstName'] ?? '').toString().trim();
          final firstLastName = (data?['firstLastName'] ?? '').toString().trim();

          if (firstName.isNotEmpty) {
            rawName = firstLastName.isNotEmpty ? '$firstName $firstLastName' : firstName;
          } else {
            rawName = data?['name']?.toString() ?? data?['fullName']?.toString() ?? user.displayName ?? '';
          }
          photo = data?['photoUrl']?.toString() ?? user.photoURL;
        }
      } catch (_) {}
    }

    if (rawName.isEmpty) {
      final savedSession = await SessionService.getSavedSession();
      if (savedSession != null) {
        rawName = savedSession['name']?.toString() ?? '';
        photo ??= savedSession['photoUrl']?.toString();
      }
    }

    setState(() {
      _userName = rawName.isNotEmpty ? rawName : 'Usuario';
      if (photo != null) _photoUrl = photo;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NesoColors.background,
      body: Stack(
        children: [
          PageView(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() => _currentIndex = index);
            },
            children: const [
              WalletScreen(),
              RechargesScreen(),
              CatalogScreen(),
            ],
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: MainBottomNavWidget(
              currentIndex: _currentIndex,
              onTap: (index) {
                setState(() => _currentIndex = index);
                _pageController.animateToPage(
                  index,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
