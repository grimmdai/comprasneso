import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import '../../data/admin_service.dart';
import '../widgets/installment_semaphore_section.dart';
import '../widgets/pending_contracts_section.dart';
import '../widgets/pending_installments_section.dart';

class AdminContractsInstallmentsScreen extends StatefulWidget {
  final AdminService adminService;
  final int initialSection;

  const AdminContractsInstallmentsScreen({
    super.key,
    required this.adminService,
    this.initialSection = 0,
  });

  @override
  State<AdminContractsInstallmentsScreen> createState() =>
      _AdminContractsInstallmentsScreenState();
}

class _AdminContractsInstallmentsScreenState
    extends State<AdminContractsInstallmentsScreen> {
  late int _selectedSection;

  @override
  void initState() {
    super.initState();
    _selectedSection = widget.initialSection.clamp(0, 2);
  }

  @override
  void didUpdateWidget(covariant AdminContractsInstallmentsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSection != widget.initialSection) {
      _selectedSection = widget.initialSection.clamp(0, 2);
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'OPERACIÓN DE FINANCIAMIENTO',
                style: TextStyle(
                  color: NesoColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Contratos y Cuotas',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _sectionTab(
                      index: 0,
                      label: 'Contratos',
                      icon: Icons.description_outlined,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _sectionTab(
                      index: 1,
                      label: 'Pagos Cuotas',
                      icon: Icons.payments_outlined,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _sectionTab(
                      index: 2,
                      label: 'Semáforo',
                      icon: Icons.traffic_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_selectedSection == 0)
                PendingContractsSection(adminService: widget.adminService)
              else if (_selectedSection == 1)
                PendingInstallmentsSection(adminService: widget.adminService)
              else
                const InstallmentSemaphoreSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTab({
    required int index,
    required String label,
    required IconData icon,
  }) {
    final selected = _selectedSection == index;
    return InkWell(
      onTap: () => setState(() => _selectedSection = index),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: selected
              ? NesoColors.primary.withValues(alpha: 0.16)
              : NesoColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? NesoColors.primary : const Color(0xFF2A2A2A),
            width: selected ? 1.3 : 1.0,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected ? NesoColors.primary : NesoColors.textMuted,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? Colors.white : NesoColors.textMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
