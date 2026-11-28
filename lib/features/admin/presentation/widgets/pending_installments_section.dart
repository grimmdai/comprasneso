import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import '../../data/admin_service.dart';
import 'recharge_item_card.dart';

class PendingInstallmentsSection extends StatelessWidget {
  final AdminService adminService;

  const PendingInstallmentsSection({super.key, required this.adminService});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'PAGOS DE CUOTAS PENDIENTES',
              style: TextStyle(
                color: NesoColors.primary,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            StreamBuilder<QuerySnapshot>(
              stream: adminService.getPendingInstallmentPaymentsStream(),
              builder: (context, snapshot) {
                final count = snapshot.hasData ? snapshot.data!.docs.length : 0;
                return _buildCountBadge(count);
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        StreamBuilder<QuerySnapshot>(
          stream: adminService.getPendingInstallmentPaymentsStream(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(
                    child: CircularProgressIndicator(
                        color: NesoColors.primary, strokeWidth: 2)),
              );
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return _buildEmptyState(
                icon: Icons.payments_outlined,
                message: 'No hay pagos de cuotas pendientes por verificar',
              );
            }

            final docs = snapshot.data!.docs;

            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: docs.length,
              itemBuilder: (context, index) {
                final doc = docs[index];
                final data = doc.data() as Map<String, dynamic>;
                final docId = doc.id;
                final countToPay = data['installmentsCountToPay'];
                final summaryText = countToPay != null
                    ? 'Pago de $countToPay cuota(s)'
                    : 'Abono / adelanto de cuota';

                return RechargeItemCard(
                  data: data,
                  docId: docId,
                  badgeLabel: 'CUOTA',
                  extraSummary: summaryText,
                  approveButtonLabel: 'Aprobar Cuota',
                  onApprove: () async {
                    try {
                      await adminService.approveInstallmentPayment(
                        docId: docId,
                        paymentData: data,
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content:
                                Text('¡Pago de cuota aprobado y acreditado!'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Error al aprobar cuota: $e'),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      }
                    }
                  },
                  onReject: () async {
                    try {
                      await adminService.rejectInstallmentPayment(docId);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Pago de cuota rechazado'),
                              backgroundColor: Colors.orange),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text('Error al rechazar cuota: $e'),
                              backgroundColor: Colors.redAccent),
                        );
                      }
                    }
                  },
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildCountBadge(int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: NesoColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
            color: NesoColors.primary.withValues(alpha: 0.3), width: 0.5),
      ),
      child: Text(
        '$count PENDIENTES',
        style: const TextStyle(
            color: NesoColors.primary,
            fontSize: 8,
            fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildEmptyState({required IconData icon, required String message}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24),
      alignment: Alignment.center,
      child: Column(
        children: [
          Icon(icon, color: NesoColors.textMuted, size: 36),
          const SizedBox(height: 8),
          Text(message,
              style:
                  const TextStyle(color: NesoColors.textMuted, fontSize: 11)),
        ],
      ),
    );
  }
}
