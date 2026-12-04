import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/tour/neso_guided_tour.dart';
import 'package:comprasneso/core/tour/neso_tour_keys.dart';
import 'package:comprasneso/core/tour/neso_tour_storage.dart';
import 'package:comprasneso/core/update/github_release_update_service.dart';
import 'package:comprasneso/core/update/mandatory_update_banner.dart';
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
  final NesoTourKeys _tourKeys = NesoTourKeys();
  late final NesoGuidedTourController _tourController;

  final GitHubReleaseUpdateService _updateService =
      GitHubReleaseUpdateService();
  GitHubReleaseInfo? _mandatoryRelease;

  String _userName = 'Usuario';
  String? _photoUrl;

  @override
  void initState() {
    super.initState();

    _tourController = NesoGuidedTourController(
      steps: NesoTourStepsFactory.buildDefaultSteps(_tourKeys),
      onSwitchTab: (index) async {
        if (!mounted) return;
        setState(() => _currentIndex = index);
        if (_pageController.hasClients) {
          await _pageController.animateToPage(
            index,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
          );
        }
      },
      onFinished: () async {
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid != null) {
          await NesoTourStorage.markTourCompleted(uid);
        }
        if (mounted && _currentIndex != 0) {
          setState(() => _currentIndex = 0);
          if (_pageController.hasClients) {
            await _pageController.animateToPage(
              0,
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
            );
          }
        }
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeStartupFlow();
    });
  }

  Future<void> _initializeStartupFlow() async {
    await _loadHeaderUserData();
    await _checkMandatoryGitHubUpdate();
    if (!mounted || _mandatoryRelease != null) return;
    await _checkInstallmentsAndRescission();
    await _maybeStartGuidedTour();
  }

  Future<void> _checkMandatoryGitHubUpdate() async {
    if (!mounted) return;
    try {
      final release = await _updateService.checkMandatoryUpdate();
      if (!mounted || release == null) return;
      setState(() => _mandatoryRelease = release);
    } catch (_) {}
  }

  Future<void> _maybeStartGuidedTour() async {
    if (!mounted) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    bool isRegistrationCompleted = true;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (doc.exists) {
        final data = doc.data();
        final flagComplete = data?['isProfileComplete'] == true;
        final firstName = (data?['firstName'] ?? '').toString().trim();
        final docNumber = (data?['docNumber'] ?? '').toString().trim();
        isRegistrationCompleted =
            flagComplete || firstName.isNotEmpty || docNumber.isNotEmpty;
      }
    } catch (_) {
      isRegistrationCompleted = true;
    }

    final shouldShow = await NesoTourStorage.shouldShowTour(
      uid: user.uid,
      isAuthenticated: true,
      isRegistrationCompleted: isRegistrationCompleted,
    );

    if (!shouldShow || !mounted) return;

    for (int i = 0; i < 8; i++) {
      if (!mounted) return;
      if (_tourKeys.profileHeader.currentContext != null) break;
      await Future<void>.delayed(const Duration(milliseconds: 160));
    }

    if (mounted) {
      await _tourController.start();
    }
  }

  Future<void> _checkInstallmentsAndRescission() async {
    final rescindedList = await InstallmentLifecycleService
        .evaluateUserInstallmentsAndRescission();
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
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16),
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
                await InstallmentLifecycleService.markRescissionAlertShown(
                    contractId);
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Entendido',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    }
  }

  @override
  void dispose() {
    _tourController.dispose();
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
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        if (doc.exists) {
          final data = doc.data();
          final firstName = (data?['firstName'] ?? '').toString().trim();
          final firstLastName = (data?['firstLastName'] ?? '').toString().trim();

          if (firstName.isNotEmpty) {
            rawName = firstLastName.isNotEmpty
                ? '$firstName $firstLastName'
                : firstName;
          } else {
            rawName = data?['name']?.toString() ??
                data?['fullName']?.toString() ??
                user.displayName ??
                '';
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

    if (mounted) {
      setState(() {
        _userName = rawName.isNotEmpty ? rawName : 'Usuario';
        if (photo != null) _photoUrl = photo;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        NesoGuidedTourOverlay(
          controller: _tourController,
          child: Scaffold(
            backgroundColor: NesoColors.background,
            body: Stack(
              children: [
                PageView(
                  controller: _pageController,
                  physics: _tourController.isVisible
                      ? const NeverScrollableScrollPhysics()
                      : null,
                  onPageChanged: (index) {
                    setState(() => _currentIndex = index);
                  },
                  children: [
                    WalletScreen(tourKeys: _tourKeys),
                    RechargesScreen(tourKeys: _tourKeys),
                    CatalogScreen(tourKeys: _tourKeys),
                  ],
                ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    ignoring: _tourController.isVisible,
                    child: MainBottomNavWidget(
                      currentIndex: _currentIndex,
                      onTap: (index) {
                        setState(() => _currentIndex = index);
                        _pageController.animateToPage(
                          index,
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeInOut,
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_mandatoryRelease != null)
          Positioned.fill(
            child: MandatoryUpdateOverlay(
              release: _mandatoryRelease!,
              service: _updateService,
            ),
          ),
      ],
    );
  }
}
