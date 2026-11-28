import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';

class ContractPaymentTimerAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final String formattedTime;
  final VoidCallback onCancelConfirmed;

  const ContractPaymentTimerAppBar({
    super.key,
    required this.formattedTime,
    required this.onCancelConfirmed,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      automaticallyImplyLeading: false,
      title: Row(
        children: [
          const Icon(Icons.timer_outlined, color: NesoColors.primary, size: 20),
          const SizedBox(width: 6),
          Text(
            'Tiempo: $formattedTime',
            style: const TextStyle(
              color: NesoColors.primary,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
      actions: [
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
          icon: const Icon(Icons.close_rounded, size: 18),
          label: const Text(
            'Cancelar',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
          ),
          onPressed: () {
            showDialog(
              context: context,
              builder: (dialogContext) => AlertDialog(
                backgroundColor: NesoColors.surface,
                title: const Text(
                  '¿Cancelar pago del contrato?',
                  style: TextStyle(color: Colors.white),
                ),
                content: const Text(
                  'Si cancelas ahora, perderás el proceso de reporte de pago actual.',
                  style: TextStyle(color: NesoColors.textMuted),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Continuar pagando'),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      onCancelConfirmed();
                    },
                    child: const Text(
                      'Sí, cancelar',
                      style: TextStyle(color: Colors.redAccent),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
