import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class AdminFloatingNav extends StatelessWidget {
  final int currentIndex;
  final int contractsAndInstallmentsBadge;
  final int rechargesBadge;
  final int supportBadge;
  final ValueChanged<int> onTap;

  const AdminFloatingNav({
    super.key,
    required this.currentIndex,
    required this.contractsAndInstallmentsBadge,
    required this.rechargesBadge,
    required this.supportBadge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 22),
      height: 66,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(
                color: const Color(0xFF2A2A2A).withValues(alpha: 0.75),
                width: 1.2,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildTab(
                  index: 0,
                  icon: Icons.dashboard_rounded,
                  label: 'Resumen',
                  badgeCount: 0,
                ),
                _buildTab(
                  index: 1,
                  icon: Icons.assignment_turned_in_rounded,
                  label: 'Contratos',
                  badgeCount: contractsAndInstallmentsBadge,
                ),
                _buildTab(
                  index: 2,
                  icon: Icons.bolt_rounded,
                  label: 'Recargas',
                  badgeCount: rechargesBadge,
                ),
                _buildTab(
                  index: 3,
                  icon: Icons.support_agent_rounded,
                  label: 'Soporte',
                  badgeCount: supportBadge,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTab({
    required int index,
    required IconData icon,
    required String label,
    required int badgeCount,
  }) {
    final isSelected = currentIndex == index;
    final hasBadge = badgeCount > 0;

    return GestureDetector(
      onTap: () => onTap(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: EdgeInsets.symmetric(
          horizontal: isSelected ? 12 : 10,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: isSelected ? NesoColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  icon,
                  color: isSelected ? Colors.black : Colors.grey,
                  size: 20,
                ),
                if (hasBadge)
                  Positioned(
                    top: -6,
                    right: -8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4.5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.black : Colors.redAccent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        badgeCount > 99 ? '99+' : '$badgeCount',
                        style: TextStyle(
                          color: isSelected ? NesoColors.primary : Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            if (isSelected) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
