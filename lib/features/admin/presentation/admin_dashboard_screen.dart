import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/services/local_notification_service.dart';
import 'package:comprasneso/core/utils/admin_helper.dart';
import 'package:comprasneso/features/auth/presentation/login_screen.dart';
import '../data/admin_service.dart';
import '../data/admin_support_service.dart';
import 'screens/admin_broadcast_screen.dart';
import 'screens/admin_contracts_installments_screen.dart';
import 'screens/admin_overview_screen.dart';
import 'screens/admin_recharges_screen.dart';
import 'screens/admin_support_screen.dart';
import 'widgets/admin_floating_nav.dart';

class AdminDashboardScreen extends StatefulWidget {
  AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final AdminService _adminService = AdminService();
  final AdminSupportService _supportService = AdminSupportService();
  final PageController _pageController = PageController();

  int _currentIndex = 0;
  int _contractsInitialSection = 0;

  int _pendingRecharges = 0;
  int _pendingContracts = 0;
  int _pendingInstallments = 0;
  int _unreadSupportMessages = 0;

  bool _rechargesReady = false;
  bool _contractsReady = false;
  bool _installmentsReady = false;
  bool _supportReady = false;

  StreamSubscription<QuerySnapshot>? _rechargesSub;
  StreamSubscription<QuerySnapshot>? _contractsSub;
  StreamSubscription<QuerySnapshot>? _installmentsSub;
  StreamSubscription<int>? _supportSub;

  @override
  void initState() {
    super.initState();
    if (AdminHelper.isCurrentAdmin()) {
      _listenToPendingAlerts();
    }
  }

  void _listenToPendingAlerts() {
    _rechargesSub = _adminService.getPendingRechargesStream().listen((snap) {
      final nextCount = snap.docs.length;
      if (_rechargesReady && nextCount > _pendingRecharges) {
        _triggerLocalAlert(
          id: 9001,
          title: 'Nueva Recarga Pendiente',
          body: 'Hay $nextCount recarga(s) por verificar en Compras NESO.',
        );
      }
      if (mounted) {
        setState(() {
          _pendingRecharges = nextCount;
          _rechargesReady = true;
        });
      }
    });

    _contractsSub = _adminService.getPendingContractsStream().listen((snap) {
      final nextCount = snap.docs.length;
      if (_contractsReady && nextCount > _pendingContracts) {
        _triggerLocalAlert(
          id: 9002,
          title: 'Nuevo Contrato Pendiente',
          body: 'Hay $nextCount contrato(s) por validar en Compras NESO.',
        );
      }
      if (mounted) {
        setState(() {
          _pendingContracts = nextCount;
          _contractsReady = true;
        });
      }
    });

    _installmentsSub =
        _adminService.getPendingInstallmentPaymentsStream().listen((snap) {
      final nextCount = snap.docs.length;
      if (_installmentsReady && nextCount > _pendingInstallments) {
        _triggerLocalAlert(
          id: 9003,
          title: 'Nuevo Pago de Cuota',
          body: 'Hay $nextCount pago(s) de cuota por revisar.',
        );
      }
      if (mounted) {
        setState(() {
          _pendingInstallments = nextCount;
          _installmentsReady = true;
        });
      }
    });

    _supportSub =
        _supportService.getUnreadMessagesCountStream().listen((nextCount) {
      if (_supportReady && nextCount > _unreadSupportMessages) {
        _triggerLocalAlert(
          id: 9004,
          title: 'Nuevo Mensaje de Soporte',
          body: 'Tienes $nextCount mensaje(s) sin leer de clientes.',
        );
      }
      if (mounted) {
        setState(() {
          _unreadSupportMessages = nextCount;
          _supportReady = true;
        });
      }
    });
  }

  void _triggerLocalAlert({
    required int id,
    required String title,
    required String body,
  }) {
    unawaited(
      LocalNotificationService.showNotification(
        id: id,
        title: title,
        body: body,
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$title · $body'),
        backgroundColor: NesoColors.surface,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _goToTab(int index, {int? contractsSection}) {
    setState(() {
      _currentIndex = index;
      if (contractsSection != null) {
        _contractsInitialSection = contractsSection;
      }
    });
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _logoutAdmin() async {
    await _adminService.logoutAdmin();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  void dispose() {
    _rechargesSub?.cancel();
    _contractsSub?.cancel();
    _installmentsSub?.cancel();
    _supportSub?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!AdminHelper.isCurrentAdmin()) {
      return const Scaffold(
        backgroundColor: NesoColors.background,
        body: Center(
          child: Text(
            'Acceso Restringido',
            style: TextStyle(
              color: Colors.redAccent,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: NesoColors.background,
      body: Stack(
        children: [
          PageView(
            controller: _pageController,
            onPageChanged: (index) => setState(() => _currentIndex = index),
            children: [
              AdminOverviewScreen(
                adminService: _adminService,
                pendingRecharges: _pendingRecharges,
                pendingContracts: _pendingContracts,
                pendingInstallments: _pendingInstallments,
                onSelectTab: (tabIndex) {
                  if (tabIndex == 1 &&
                      _pendingContracts == 0 &&
                      _pendingInstallments > 0) {
                    _goToTab(1, contractsSection: 1);
                  } else {
                    _goToTab(tabIndex);
                  }
                },
                onLogout: _logoutAdmin,
              ),
              AdminContractsInstallmentsScreen(
                adminService: _adminService,
                initialSection: _contractsInitialSection,
              ),
              AdminRechargesScreen(
                adminService: _adminService,
              ),
              const AdminBroadcastScreen(),
              AdminSupportScreen(
                supportService: _supportService,
              ),
            ],
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: AdminFloatingNav(
              currentIndex: _currentIndex,
              contractsAndInstallmentsBadge:
                  _pendingContracts + _pendingInstallments,
              rechargesBadge: _pendingRecharges,
              supportBadge: _unreadSupportMessages,
              onTap: (tabIndex) => _goToTab(tabIndex),
            ),
          ),
        ],
      ),
    );
  }
}
