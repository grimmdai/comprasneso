import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import '../../data/admin_service.dart';
import '../widgets/pending_recharges_section.dart';

class AdminRechargesScreen extends StatelessWidget {
  final AdminService adminService;

  const AdminRechargesScreen({
    super.key,
    required this.adminService,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NesoColors.background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'WALLET Y JUEGOS · NESO',
                style: TextStyle(
                  color: NesoColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Solicitudes de Recarga',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              PendingRechargesSection(adminService: adminService),
            ],
          ),
        ),
      ),
    );
  }
}
