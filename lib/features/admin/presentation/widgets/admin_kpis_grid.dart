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
            title: 'Usuarios',
            value: '$totalUsers',
            subtitle: 'Registrados',
            icon: Icons.people_outline_rounded,
            accentColor: Colors.cyanAccent,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 6,
          child: _buildCell(
            title: 'Wallet Pool',
            value: '\$${totalWalletPoolUSD.toStringAsFixed(2)}',
            subtitle: 'Saldo total en sistema',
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
        color: const Color(0xFF151515),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF2A2A2A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: NesoColors.textMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Icon(icon, color: accentColor, size: 18),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              color: NesoColors.textMuted,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }
}
