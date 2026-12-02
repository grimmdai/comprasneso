import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import '../../data/admin_service.dart';
import 'recharge_item_card.dart';

class PendingRechargesSection extends StatelessWidget {
  final AdminService adminService;

  const PendingRechargesSection({super.key, required this.adminService});

  double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().replaceAll(',', '.')) ?? 0.0;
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
              'Solicitudes de recarga',
              style: TextStyle(
                color: NesoColors.primary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            StreamBuilder<QuerySnapshot>(
              stream: adminService.getPendingRechargesStream(),
              builder: (context, snapshot) {
                final count = snapshot.hasData ? snapshot.data!.docs.length : 0;
                return _buildCountBadge(count);
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        StreamBuilder<QuerySnapshot>(
          stream: adminService.getPendingRechargesStream(),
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
                icon: Icons.check_circle_outline_rounded,
                message: 'No hay pagos de recarga pendientes por verificar',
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
                final status = (data['status'] ?? 'pending').toString();
                final isAwaitingFinalization =
                    status == 'awaiting_finalization';
                final userId = (data['userId'] ?? '').toString();
                final amountUSD = _toDouble(data['amountUSD']);
                final amountVES = _toDouble(data['amountVES']);
                final paymentMethod = (data['paymentMethod'] ?? '').toString();
                final reference = (data['reference'] ?? '').toString();
                final typeLabel = data['type']?.toString() ?? 'Recarga Wallet';
                final extraInfo = data['serviceName'] != null
                    ? '${data['serviceName']} · ${data['packageTitle'] ?? ''}'
                    : null;

                return RechargeItemCard(
                  data: data,
                  docId: docId,
                  isAwaitingFinalization: isAwaitingFinalization,
                  badgeLabel: typeLabel,
                  extraSummary: extraInfo,
                  finalizeButtonLabel: 'Finalizado',
                  onFinalize: () async {
                    try {
                      await adminService.finalizeRecharge(
                        docId: docId,
                        rechargeData: data,
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Recarga marcada como finalizada y notificación enviada',
                            ),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Error al finalizar recarga: $e'),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      }
                    }
                  },
                  onApprove: () async {
                    try {
                      await adminService.approveRecharge(
                        docId: docId,
                        userId: userId,
                        amountUSD: amountUSD,
                        amountVES: amountVES,
                        paymentMethod: paymentMethod,
                        reference: reference,
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              isAwaitingFinalization
                                  ? 'Recarga lista para finalizar'
                                  : '¡Pago procesado con éxito!',
                            ),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Error al aprobar: $e'),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      }
                    }
                  },
                  onReject: () async {
                    try {
                      await adminService.rejectRecharge(docId);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Pago rechazado correctamente'),
                            backgroundColor: Colors.orange,
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Error al rechazar: $e'),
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
        '$count activas',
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
