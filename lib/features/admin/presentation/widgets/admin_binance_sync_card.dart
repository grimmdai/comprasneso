import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class AdminBinanceSyncCard extends StatelessWidget {
  final double totalWalletPoolUSD;

  const AdminBinanceSyncCard({
    super.key,
    required this.totalWalletPoolUSD,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF050508),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFF0B90B).withValues(alpha: 0.3), width: 0.8),
      ),
      child: Row(
        children: [
          const Icon(Icons.shield_outlined, color: Color(0xFFF0B90B), size: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Respaldo Binance Card: \$${totalWalletPoolUSD.toStringAsFixed(2)} USDT',
              style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w500),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Colors.green.withValues(alpha: 0.4), width: 0.5),
            ),
            child: const Text(
              '1:1 PEG',
              style: TextStyle(color: Colors.greenAccent, fontSize: 8, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
