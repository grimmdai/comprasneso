import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/utils/payment_discount_helper.dart';

class CheckoutPaymentMethodsSection extends StatefulWidget {
  final Map? selectedExternalMethod;
  final double walletBalance;
  final double requiredAmountUSD;
  final Function(Map) onExternalMethodSelected;

  const CheckoutPaymentMethodsSection({
    super.key,
    required this.selectedExternalMethod,
    required this.walletBalance,
    required this.requiredAmountUSD,
    required this.onExternalMethodSelected,
  });

  @override
  State<CheckoutPaymentMethodsSection> createState() =>
      _CheckoutPaymentMethodsSectionState();
}

class _CheckoutPaymentMethodsSectionState
    extends State<CheckoutPaymentMethodsSection> {
  String? _expandedCategory;

  Map<String, dynamic> get _walletMethodData => {
        'id': 'wallet_balance',
        'title': 'Saldo Wallet NESO',
        'type': 'Wallet',
        'bank': 'Saldo Wallet NESO',
        'isWallet': true,
      };

  @override
  Widget build(BuildContext context) {
    final bool isWalletSelected =
        widget.selectedExternalMethod?['isWallet'] == true ||
            widget.selectedExternalMethod?['id'] == 'wallet_balance';
    final bool hasEnoughBalance =
        widget.walletBalance >= widget.requiredAmountUSD;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Elige con qué deseas pagar',
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        InkWell(
          onTap: () {
            setState(() => _expandedCategory = null);
            widget.onExternalMethodSelected(_walletMethodData);
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: isWalletSelected
                  ? NesoColors.primary.withValues(alpha: 0.15)
                  : NesoColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isWalletSelected
                    ? NesoColors.primary
                    : const Color(0xFF2A2A2A),
                width: isWalletSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.account_balance_wallet_rounded,
                        color: NesoColors.primary,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Saldo en Wallet NESO',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Disponible: \$${widget.walletBalance.toStringAsFixed(2)} USD',
                              style: TextStyle(
                                color: hasEnoughBalance
                                    ? Colors.greenAccent
                                    : Colors.redAccent,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (isWalletSelected)
                  const Icon(
                    Icons.check_circle_rounded,
                    color: NesoColors.primary,
                    size: 22,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        _buildExpandableCategory(
          categoryKey: 'Pago Móvil',
          title: 'Pago Móvil',
          icon: Icons.phone_android_rounded,
          subOptions: [
            {
              'title': 'Pago Móvil - Bancamiga',
              'type': 'Pago Móvil',
              'bank': 'Bancamiga',
              'document': 'V-30707210',
              'phone': '04220578616',
              'logo': 'assets/images/bancamiga.png',
            },
            {
              'title': 'Pago Móvil - BBVA Provincial',
              'type': 'Pago Móvil',
              'bank': 'BBVA Provincial',
              'document': 'V-30707210',
              'phone': '04220578616',
              'logo': 'assets/images/bbva.png',
            },
          ],
        ),
        const SizedBox(height: 10),
        _buildExpandableCategory(
          categoryKey: 'Transferencia Bancaria',
          title: 'Transferencia Bancaria',
          icon: Icons.account_balance_rounded,
          subOptions: [
            {
              'title': 'Transferencia - Bancamiga',
              'type': 'Transferencia Bancaria',
              'bank': 'Bancamiga',
              'holder': 'Daniel Eduardo Martínez Brito',
              'document': 'V-30707210',
              'accountNumber': '01720902769028808666',
              'logo': 'assets/images/bancamiga.png',
            },
            {
              'title': 'Transferencia - BBVA Provincial',
              'type': 'Transferencia Bancaria',
              'bank': 'BBVA Provincial',
              'holder': 'Daniel Eduardo Martínez Brito',
              'document': 'V-30707210',
              'accountNumber': '01080046330100381495',
              'logo': 'assets/images/bbva.png',
            },
          ],
        ),
        const SizedBox(height: 10),
        _buildDirectLogoCard(
          methodData: {
            'title': 'PayPal (USD)',
            'type': 'Plataforma Internacional',
            'bank': 'PayPal',
            'email': 'grimmsstore@gmail.com',
            'logo': 'assets/images/paypal.png',
          },
        ),
        const SizedBox(height: 10),
        _buildDirectLogoCard(
          methodData: {
            'title': 'Binance Pay / USDT',
            'type': 'Criptomonedas',
            'bank': 'Binance',
            'email': 'grimmsstore@gmail.com',
            'binanceId': '819724786',
            'logo': 'assets/images/binance.png',
          },
        ),
        const SizedBox(height: 10),
        _buildDirectLogoCard(
          methodData: {
            'title': 'Airtm',
            'type': 'Plataforma Internacional',
            'bank': 'Airtm',
            'link': 'airtm.me/grimm0809',
            'logo': 'assets/images/airtm.png',
          },
        ),
      ],
    );
  }

  Widget _buildDiscountBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: const BoxDecoration(
        color: Colors.red,
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(12),
          bottomLeft: Radius.circular(8),
        ),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildExpandableCategory({
    required String categoryKey,
    required String title,
    required IconData icon,
    required List subOptions,
  }) {
    final bool isExpanded = _expandedCategory == categoryKey;
    final bool containsSelected = subOptions.any(
      (opt) => widget.selectedExternalMethod?['title'] == opt['title'],
    );

    return Container(
      decoration: BoxDecoration(
        color: NesoColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: containsSelected ? NesoColors.primary : const Color(0xFF2A2A2A),
          width: containsSelected ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: [
          ListTile(
            onTap: () => setState(
              () => _expandedCategory = isExpanded ? null : categoryKey,
            ),
            leading: Icon(
              icon,
              color: containsSelected ? NesoColors.primary : NesoColors.textMuted,
            ),
            title: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            trailing: Icon(
              isExpanded
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              color: Colors.white,
            ),
          ),
          if (isExpanded) ...[
            const Divider(color: Color(0xFF2A2A2A), height: 1),
            Padding(
              padding: const EdgeInsets.all(10.0),
              child: Column(
                children: subOptions.map<Widget>((subOpt) {
                  final mapOpt = Map<String, dynamic>.from(subOpt as Map);
                  final bool isSubSelected =
                      widget.selectedExternalMethod?['title'] ==
                          mapOpt['title'];
                  return InkWell(
                    onTap: () => widget.onExternalMethodSelected(mapOpt),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isSubSelected
                            ? NesoColors.primary.withValues(alpha: 0.2)
                            : const Color(0xFF1E1E1E),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSubSelected
                              ? NesoColors.primary
                              : Colors.transparent,
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          SizedBox(
                            width: 110,
                            height: 36,
                            child: Image.asset(
                              mapOpt['logo'].toString(),
                              fit: BoxFit.contain,
                            ),
                          ),
                          if (isSubSelected)
                            const Icon(
                              Icons.check_circle_rounded,
                              color: NesoColors.primary,
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDirectLogoCard({required Map<String, dynamic> methodData}) {
    final bool isSelected =
        widget.selectedExternalMethod?['title'] == methodData['title'];
    final badgeText = PaymentDiscountHelper.badgeTextForMethod(methodData);

    return Stack(
      children: [
        InkWell(
          onTap: () {
            setState(() => _expandedCategory = null);
            widget.onExternalMethodSelected(methodData);
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isSelected
                  ? NesoColors.primary.withValues(alpha: 0.15)
                  : NesoColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? NesoColors.primary : const Color(0xFF2A2A2A),
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SizedBox(
                  width: 130,
                  height: 40,
                  child: Image.asset(
                    methodData['logo'].toString(),
                    fit: BoxFit.contain,
                  ),
                ),
                if (isSelected)
                  const Icon(
                    Icons.check_circle_rounded,
                    color: NesoColors.primary,
                    size: 22,
                  ),
              ],
            ),
          ),
        ),
        if (badgeText != null)
          Positioned(
            top: 0,
            right: 0,
            child: _buildDiscountBadge(badgeText),
          ),
      ],
    );
  }
}
