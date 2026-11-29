import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class CalendarMonthItemCard extends StatelessWidget {
  final Map itemData;
  final double amount;

  const CalendarMonthItemCard({
    super.key,
    required this.itemData,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    final isPaid = itemData['isPaid'] == true;
    final isOverdue = itemData['isOverdue'] == true;
    final isDueSoon = itemData['isDueSoon'] == true;

    Color itemColor = NesoColors.primary;
    String stateLabel = 'Pendiente';
    if (isPaid) {
      itemColor = Colors.greenAccent;
      stateLabel = 'Pagada';
    } else if (isOverdue) {
      itemColor = Colors.redAccent;
      stateLabel = 'Vencida';
    } else if (isDueSoon) {
      itemColor = Colors.amberAccent;
      stateLabel = 'Por vencer';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: NesoColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: itemColor.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (itemData['title'] ?? 'Cuota de financiamiento').toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${itemData['clearDateText']} • $stateLabel',
                  style: TextStyle(
                    color: itemColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '\$${amount.toStringAsFixed(2)}',
            style: TextStyle(
              color: itemColor,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
