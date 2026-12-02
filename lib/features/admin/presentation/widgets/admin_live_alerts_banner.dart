import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class AdminLiveAlertsBanner extends StatelessWidget {
  final int pendingRecharges;
  final int pendingContracts;
  final int pendingInstallments;
  final ValueChanged<int> onSelectTab;

  const AdminLiveAlertsBanner({
    super.key,
    required this.pendingRecharges,
    required this.pendingContracts,
    required this.pendingInstallments,
    required this.onSelectTab,
  });

  int get totalPending =>
      pendingRecharges + pendingContracts + pendingInstallments;

  @override
  Widget build(BuildContext context) {
    final hasPending = totalPending > 0;
    final accent = hasPending ? NesoColors.primary : Colors.greenAccent;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: NesoColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accent.withValues(alpha: 0.4),
          width: 1.1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  hasPending
                      ? Icons.notifications_active_rounded
                      : Icons.verified_rounded,
                  color: accent,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasPending
                          ? '$totalPending solicitud(es) esperando revisión'
                          : 'Todo al día · Sin pendientes urgentes',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Toca un contador para ir directo a su pantalla',
                      style: TextStyle(
                        color: NesoColors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _quickPill(
                  label: 'Recargas',
                  count: pendingRecharges,
                  color: Colors.amberAccent,
                  onTap: () => onSelectTab(2),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _quickPill(
                  label: 'Contratos',
                  count: pendingContracts,
                  color: NesoColors.primary,
                  onTap: () => onSelectTab(1),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _quickPill(
                  label: 'Cuotas',
                  count: pendingInstallments,
                  color: Colors.cyanAccent,
                  onTap: () => onSelectTab(1),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _quickPill({
    required String label,
    required int count,
    required Color color,
    required VoidCallback onTap,
  }) {
    final active = count > 0;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: active
              ? color.withValues(alpha: 0.13)
              : const Color(0xFF151515),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color:
                active ? color.withValues(alpha: 0.5) : const Color(0xFF2A2A2A),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: active ? color : Colors.white12,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  color: active ? Colors.black : NesoColors.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
