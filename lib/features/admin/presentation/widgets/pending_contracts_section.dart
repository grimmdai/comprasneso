import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import '../../data/admin_service.dart';
import 'recharge_item_card.dart';

class PendingContractsSection extends StatelessWidget {
  final AdminService adminService;

  const PendingContractsSection({super.key, required this.adminService});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'CONTRATOS PENDIENTES POR VALIDAR',
              style: TextStyle(
                color: NesoColors.primary,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            StreamBuilder<QuerySnapshot>(
              stream: adminService.getPendingContractsStream(),
              builder: (context, snapshot) {
                final count = snapshot.hasData ? snapshot.data!.docs.length : 0;
                return _buildCountBadge(count);
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        StreamBuilder<QuerySnapshot>(
          stream: adminService.getPendingContractsStream(),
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
                icon: Icons.description_outlined,
                message: 'No hay contratos pendientes por verificar',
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
                final userId = data['userId'] ?? '';
                final productName = data['productName'] ?? 'Equipo NESO';
                final variantLabel = data['variantLabel'] ?? 'Estándar';
                final installments = (data['installments'] ?? 0) as int;
                final installmentAmountUSD =
                    (data['installmentAmountUSD'] ?? 0.0).toDouble();
                final paymentFrequency =
                    data['paymentFrequency'] ?? 'Quincenal';
                final amountUSD = (data['amountUSD'] ?? 0.0).toDouble();
                final amountVES = (data['amountVES'] ?? 0.0).toDouble();
                final paymentMethod = data['paymentMethod'] ?? '';
                final reference = data['reference'] ?? '';

                final planText = installments <= 0
                    ? '$productName ($variantLabel) · Contado'
                    : '$productName ($variantLabel) · $installments cuotas ($paymentFrequency)';

                return RechargeItemCard(
                  data: data,
                  docId: docId,
                  badgeLabel: 'CONTRATO',
                  extraSummary: planText,
                  approveButtonLabel: 'Aprobar Contrato',
                  onApprove: () async {
                    try {
                      await adminService.approveContractOrder(
                        docId: docId,
                        userId: userId,
                        productName: productName,
                        variantLabel: variantLabel,
                        installments: installments,
                        installmentAmountUSD: installmentAmountUSD,
                        paymentFrequency: paymentFrequency,
                        amountUSD: amountUSD,
                        amountVES: amountVES,
                        paymentMethod: paymentMethod,
                        reference: reference,
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('¡Contrato aprobado con éxito!'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Error al aprobar contrato: $e'),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      }
                    }
                  },
                  onReject: () async {
                    try {
                      await adminService.rejectContractOrder(docId);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Contrato rechazado'),
                              backgroundColor: Colors.orange),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text('Error al rechazar contrato: $e'),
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
