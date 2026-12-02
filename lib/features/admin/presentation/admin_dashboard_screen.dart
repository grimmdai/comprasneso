// admin_dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:comprasneso/core/utils/admin_helper.dart';
import 'package:comprasneso/features/auth/presentation/login_screen.dart';
import '../data/admin_service.dart';
import 'widgets/admin_command_center_widget.dart';
import 'widgets/installment_semaphore_section.dart';
import 'widgets/pending_contracts_section.dart';
import 'widgets/pending_installments_section.dart';
import 'widgets/pending_recharges_section.dart';

class AdminDashboardScreen extends StatelessWidget {
  AdminDashboardScreen({super.key});

  final AdminService _adminService = AdminService();

  Future<void> _logoutAdmin(BuildContext context) async {
    await _adminService.logoutAdmin();
    if (context.mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!AdminHelper.isCurrentAdmin()) {
      return const Scaffold(
        backgroundColor: Color(0xFF000000),
        body: Center(
          child: Text(
            'Acceso Restringido',
            style: TextStyle(
                color: Colors.redAccent,
                fontSize: 16,
                fontWeight: FontWeight.bold),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      appBar: AppBar(
        backgroundColor: const Color(0xFF000000),
        elevation: 0,
        title: const Text(
          'PANEL DE ADMINISTRACIÓN // NESO',
          style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded,
                color: Colors.redAccent, size: 20),
            tooltip: 'Cerrar Sesión',
            onPressed: () => _logoutAdmin(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AdminCommandCenterWidget(adminService: _adminService),
            const SizedBox(height: 20),
            const Divider(color: Color(0xFF1A1D26), height: 1),
            const SizedBox(height: 16),
            const InstallmentSemaphoreSection(),
            const SizedBox(height: 20),
            const Divider(color: Color(0xFF1A1D26), height: 1),
            const SizedBox(height: 16),
            PendingRechargesSection(adminService: _adminService),
            const SizedBox(height: 20),
            const Divider(color: Color(0xFF1A1D26), height: 1),
            const SizedBox(height: 16),
            PendingContractsSection(adminService: _adminService),
            const SizedBox(height: 20),
            const Divider(color: Color(0xFF1A1D26), height: 1),
            const SizedBox(height: 16),
            PendingInstallmentsSection(adminService: _adminService),
          ],
        ),
      ),
    );
  }
}
