import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class VsSpecDetailCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String leftValue;
  final String rightValue;

  const VsSpecDetailCard({
    super.key,
    required this.icon,
    required this.title,
    required this.leftValue,
    required this.rightValue,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: NesoColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: NesoColors.primary),
              const SizedBox(width: 6),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: NesoColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    leftValue,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.35,
                      color: NesoColors.textLight,
                    ),
                  ),
                ),
                const VerticalDivider(
                  width: 20,
                  thickness: 1,
                  color: Colors.white12,
                ),
                Expanded(
                  child: Text(
                    rightValue,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.35,
                      color: NesoColors.textLight,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
