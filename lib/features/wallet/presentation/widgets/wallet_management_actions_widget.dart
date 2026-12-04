import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/features/wallet/presentation/client_support_tickets_screen.dart';

class WalletManagementActionsWidget extends StatelessWidget {
  final VoidCallback onGamingAccountsTap;
  final VoidCallback onPaymentMethodsTap;
  final VoidCallback onShippingAddressesTap;
  final VoidCallback? onSupportTap;

  final GlobalKey? gamingAccountsKey;
  final GlobalKey? paymentMethodsKey;
  final GlobalKey? shippingAddressesKey;
  final GlobalKey? supportKey;

  const WalletManagementActionsWidget({
    super.key,
    required this.onGamingAccountsTap,
    required this.onPaymentMethodsTap,
    required this.onShippingAddressesTap,
    this.onSupportTap,
    this.gamingAccountsKey,
    this.paymentMethodsKey,
    this.shippingAddressesKey,
    this.supportKey,
  });

  void _openSupportTickets(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ClientSupportTicketsScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Gestión de Wallet',
          style: TextStyle(
            color: NesoColors.primary,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),

        _buildActionTile(
          tileKey: gamingAccountsKey,
          icon: Icons.sports_esports_rounded,
          title: 'Cuentas de Videojuegos',
          subtitle: 'IDs de FF, COD, Roblox, Steam y más',
          isProtected: true,
          onTap: onGamingAccountsTap,
        ),
        const SizedBox(height: 8),

        _buildActionTile(
          tileKey: paymentMethodsKey,
          icon: Icons.account_balance_rounded,
          title: 'Métodos de Pago y Cobro',
          subtitle: 'Pago Móvil y Transferencias Bancarias',
          isProtected: false,
          onTap: onPaymentMethodsTap,
        ),
        const SizedBox(height: 8),

        _buildActionTile(
          tileKey: shippingAddressesKey,
          icon: Icons.local_shipping_rounded,
          title: 'Direcciones de Envío',
          subtitle: 'Oficinas Zoom y entregas Puerta a Puerta',
          isProtected: false,
          onTap: onShippingAddressesTap,
        ),

        const SizedBox(height: 8),
        _buildActionTile(
          tileKey: supportKey,
          icon: Icons.support_agent_rounded,
          title: 'Soporte NESO',
          subtitle: 'Revisa tus tickets o abre una nueva consulta',
          isProtected: false,
          onTap: onSupportTap ?? () => _openSupportTickets(context),
        ),
      ],
    );
  }

  Widget _buildActionTile({
    Key? tileKey,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isProtected,
    required VoidCallback onTap,
  }) {
    return Material(
      key: tileKey,
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: NesoColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF2A2A2A)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: NesoColors.primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: NesoColors.primary, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (isProtected) ...[
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.fingerprint_rounded,
                            color: NesoColors.primary,
                            size: 16,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: NesoColors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: NesoColors.textMuted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
