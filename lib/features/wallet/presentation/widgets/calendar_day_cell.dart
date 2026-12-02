import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class CalendarDayCell extends StatelessWidget {
  final int dayNumber;
  final bool isToday;
  final String? dayStatus;
  final double pendAmt;
  final double paidAmt;

  const CalendarDayCell({
    super.key,
    required this.dayNumber,
    required this.isToday,
    required this.dayStatus,
    required this.pendAmt,
    required this.paidAmt,
  });

  @override
  Widget build(BuildContext context) {
    Color accentColor = NesoColors.primary;
    Color bgColor = isToday
        ? NesoColors.primary.withValues(alpha: 0.12)
        : NesoColors.surface;
    String? badgeLabel;

    if (dayStatus == 'overdue' && pendAmt > 0) {
      accentColor = Colors.redAccent;
      bgColor = Colors.redAccent.withValues(alpha: 0.18);
      badgeLabel = '\$${pendAmt.toStringAsFixed(0)}';
    } else if (dayStatus == 'due_soon' && pendAmt > 0) {
      accentColor = Colors.amberAccent;
      bgColor = Colors.amberAccent.withValues(alpha: 0.18);
      badgeLabel = '\$${pendAmt.toStringAsFixed(0)}';
    } else if (dayStatus == 'pending' && pendAmt > 0) {
      accentColor = NesoColors.primary;
      bgColor = NesoColors.primary.withValues(alpha: 0.18);
      badgeLabel = '\$${pendAmt.toStringAsFixed(0)}';
    } else if (dayStatus == 'paid' && paidAmt > 0) {
      accentColor = Colors.greenAccent;
      bgColor = Colors.green.withValues(alpha: 0.18);
      badgeLabel = '✓ \$${paidAmt.toStringAsFixed(0)}';
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: (dayStatus != null || isToday)
              ? accentColor
              : const Color(0xFF2A2A2A),
          width: (dayStatus != null || isToday) ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$dayNumber',
            style: TextStyle(
              color: (dayStatus != null || isToday) ? accentColor : Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          if (badgeLabel != null)
            Text(
              badgeLabel,
              style: TextStyle(
                color: accentColor,
                fontSize: 9,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
  }
}
