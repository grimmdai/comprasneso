import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class GamingAccountCard extends StatelessWidget {
  final String game;
  final String identifier;
  final String nickname;
  final bool requiresAuth;
  final VoidCallback onDelete;

  const GamingAccountCard({
    super.key,
    required this.game,
    required this.identifier,
    required this.nickname,
    required this.requiresAuth,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: NesoColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF2A2A2A)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF2A2A2A),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              requiresAuth ? Icons.lock_person_rounded : Icons.confirmation_number_rounded,
              color: NesoColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  game,
                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                ),
                if (nickname.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Alias: $nickname',
                    style: const TextStyle(color: NesoColors.textMuted, fontSize: 11),
                  ),
                ],
                const SizedBox(height: 2),
                Text(
                  requiresAuth ? 'Usuario: $identifier' : 'UID: $identifier',
                  style: const TextStyle(color: NesoColors.primary, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
