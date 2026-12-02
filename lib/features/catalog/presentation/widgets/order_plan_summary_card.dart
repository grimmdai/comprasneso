import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import '../../data/payment_schedule_helper.dart';
import 'neso_glass_card.dart';

class OrderPlanSummaryCard extends StatelessWidget {
  final bool isAvailable;
  final double currentPrice;
  final int installments;
  final String frequency;
  final double installmentAmount;

  const OrderPlanSummaryCard({
    super.key,
    required this.isAvailable,
    required this.currentPrice,
    required this.installments,
    required this.frequency,
    required this.installmentAmount,
  });

  @override
  Widget build(BuildContext context) {
    final double inicialMonto = installmentAmount;
    final schedule = isAvailable && installments > 0
        ? PaymentScheduleHelper.buildSchedule(
            totalPrice: currentPrice,
            installments: installments,
            frequency: frequency,
          )
        : const <InstallmentScheduleItem>[];

    return NesoGlassCard(
      padding: const EdgeInsets.all(16),
      radius: 18,
      borderColor: NesoColors.primary.withOpacity(0.28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'RESUMEN DEL PEDIDO',
            style: TextStyle(
              color: NesoColors.primary,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 8),
          if (!isAvailable)
            const Text(
              'Sin disponibilidad actual',
              style: TextStyle(
                color: NesoColors.textLight,
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
              ),
            )
          else if (installments == 0)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Pagas hoy (Contado)',
                  style: TextStyle(
                    color: NesoColors.textLight,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'REF. ${currentPrice.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: NesoColors.primary,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            )
          else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Pagas hoy (Inicial)',
                  style: TextStyle(
                    color: NesoColors.textLight,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'REF. ${inicialMonto.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: NesoColors.primary,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Divider(
                height: 1,
                color: Colors.white.withOpacity(0.09),
              ),
            ),
            ...schedule.skip(1).map((item) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${item.label} · ${PaymentScheduleHelper.formatShortDate(item.date)}',
                      style: const TextStyle(
                        color: NesoColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'REF. ${item.amount.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: NesoColors.textLight,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
