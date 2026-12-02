import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import '../../data/admin_service.dart';
import '../widgets/admin_command_center_widget.dart';
import '../widgets/admin_exchange_gap_card.dart';
import '../widgets/admin_live_alerts_banner.dart';

class AdminOverviewScreen extends StatelessWidget {
  final AdminService adminService;
  final int pendingRecharges;
  final int pendingContracts;
  final int pendingInstallments;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onLogout;

  const AdminOverviewScreen({
    super.key,
    required this.adminService,
    required this.pendingRecharges,
    required this.pendingContracts,
    required this.pendingInstallments,
    required this.onSelectTab,
    required this.onLogout,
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'NESO · CENTRO DE CONTROL',
                          style: TextStyle(
                            color: NesoColors.primary,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Resumen Operativo',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: onLogout,
                    tooltip: 'Cerrar sesión',
                    icon: const Icon(
                      Icons.logout_rounded,
                      color: Colors.redAccent,
                      size: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const AdminExchangeGapCard(),
              const SizedBox(height: 14),
              AdminLiveAlertsBanner(
                pendingRecharges: pendingRecharges,
                pendingContracts: pendingContracts,
                pendingInstallments: pendingInstallments,
                onSelectTab: onSelectTab,
              ),
              const SizedBox(height: 14),
              AdminCommandCenterWidget(adminService: adminService),
            ],
          ),
        ),
      ),
    );
  }
}
