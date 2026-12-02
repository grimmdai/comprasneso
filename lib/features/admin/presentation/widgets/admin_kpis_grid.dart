import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class AdminKpisGrid extends StatelessWidget {
  final int totalUsers;
  final double totalWalletPoolUSD;

  const AdminKpisGrid({
    super.key,
    required this.totalUsers,
    required this.totalWalletPoolUSD,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 4,
          child: _buildCell(
            title: 'USUARIOS',
            value: '$totalUsers',
            subtitle: 'Activos',
            icon: Icons.people_outline_rounded,
            accentColor: Colors.cyanAccent,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 6,
          child: _buildCell(
            title: 'WALLET POOL',
            value: '\$${totalWalletPoolUSD.toStringAsFixed(2)}',
            subtitle: 'Liquidez Total (USDT)',
            icon: Icons.account_balance_wallet_outlined,
            accentColor: NesoColors.primary,
          ),
        ),
      ],
    );
  }

  Widget _buildCell({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF050508), // Negro OLED puro, cero opacidades grises feas
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accentColor.withValues(alpha: 0.25), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(color: NesoColors.textMuted, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1.0),
              ),
              Icon(icon, color: accentColor, size: 14),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: -0.5),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(color: NesoColors.textMuted, fontSize: 8),
          ),
        ],
      ),
    );
  }
}
