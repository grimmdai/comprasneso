import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/utils/product_title_formatter.dart';
import '../../data/admin_service.dart';
import 'recharge_item_card.dart';

class PendingContractsSection extends StatelessWidget {
  final AdminService adminService;

  const PendingContractsSection({super.key, required this.adminService});

  double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().replaceAll(',', '.')) ?? 0.0;
  }

  int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Contratos pendientes',
              style: TextStyle(
                color: NesoColors.primary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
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
                    color: NesoColors.primary,
                    strokeWidth: 2.2,
                  ),
                ),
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
                final userId = (data['userId'] ?? '').toString();
                final rawProductName =
                    (data['productName'] ?? 'Equipo NESO').toString();
                final rawVariantLabel =
                    (data['variantLabel'] ?? 'Estándar').toString();
                final cleanProductName =
                    ProductTitleFormatter.cleanBaseName(rawProductName);
                final cleanVariant = ProductTitleFormatter.cleanVariantLabel(
                  rawVariantLabel,
                  modelName: rawProductName,
                );
                final effectiveVariant =
                    cleanVariant.isNotEmpty ? cleanVariant : 'Estándar';
                final formattedProduct =
                    ProductTitleFormatter.formatModelAndVariant(
                  cleanProductName,
                  effectiveVariant,
                  separator: '•',
                );
                final installments = _toInt(data['installments']);
                final installmentAmountUSD =
                    _toDouble(data['installmentAmountUSD']);
                final paymentFrequency =
                    (data['paymentFrequency'] ?? 'Quincenal').toString();
                final amountUSD = _toDouble(data['amountUSD']);
                final amountVES = _toDouble(data['amountVES']);
                final paymentMethod = (data['paymentMethod'] ?? '').toString();
                final reference = (data['reference'] ?? '').toString();

                final planText = installments <= 0
                    ? '$formattedProduct · Contado'
                    : '$formattedProduct · $installments cuotas ($paymentFrequency)';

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
                        productName: cleanProductName,
                        variantLabel: effectiveVariant,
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
                            backgroundColor: Colors.orange,
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Error al rechazar contrato: $e'),
                            backgroundColor: Colors.redAccent,
                          ),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: NesoColors.primary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: NesoColors.primary.withValues(alpha: 0.35),
        ),
      ),
      child: Text(
        '$count pendientes',
        style: const TextStyle(
          color: NesoColors.primary,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildEmptyState({required IconData icon, required String message}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
      decoration: BoxDecoration(
        color: NesoColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF2A2A2A)),
      ),
      alignment: Alignment.center,
      child: Column(
        children: [
          Icon(icon, color: NesoColors.textMuted, size: 36),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: NesoColors.textMuted, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}
