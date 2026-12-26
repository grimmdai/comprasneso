import 'package:flutter/material.dart';
import 'package:comprasneso/core/config/neso_payment_config.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/services/neso_paypal_service.dart';
import 'package:comprasneso/core/services/neso_verified_payment_recorder.dart';
import 'package:comprasneso/core/utils/payment_discount_helper.dart';
import 'package:comprasneso/features/payments/paypal_checkout_flow_screen.dart';
import 'installment_payment_details_screen.dart';

class InstallmentCheckoutScreen extends StatefulWidget {
  final List pendingInstallments;
  final String modeLabel;
  final int? installmentsCountToPay;
  final double baseAmountUSD;
  final double amountVES;
  final double bcvRate;

  const InstallmentCheckoutScreen({
    super.key,
    required this.pendingInstallments,
    required this.modeLabel,
    required this.installmentsCountToPay,
    required this.baseAmountUSD,
    required this.amountVES,
    required this.bcvRate,
  });

  @override
  State<InstallmentCheckoutScreen> createState() =>
      _InstallmentCheckoutScreenState();
}

class _InstallmentCheckoutScreenState extends State<InstallmentCheckoutScreen> {
  String? _expandedCategory;
  Map? _selectedFinalMethod;
  bool _isSavingPayPal = false;

  double get _effectiveAmountUSD {
    final rate =
        PaymentDiscountHelper.discountRateForMethod(_selectedFinalMethod);
    return widget.baseAmountUSD * (1.0 - rate);
  }

  Future<void> _handleContinuePressed() async {
    if (_selectedFinalMethod == null || _isSavingPayPal) return;
    final methodMap = Map<String, dynamic>.from(_selectedFinalMethod!);

    if (methodMap['provider'] == 'paypal_checkout') {
      final result = await Navigator.push<PayPalCaptureResult>(
        context,
        MaterialPageRoute(
          builder: (_) => PayPalCheckoutFlowScreen(
            amountUSD: _effectiveAmountUSD,
            flowType: 'installment',
            description: 'Cuotas: ${widget.modeLabel}',
            referenceId: 'installments_${widget.pendingInstallments.length}',
          ),
        ),
      );
      if (!mounted || result == null || !result.verified) return;

      setState(() => _isSavingPayPal = true);
      try {
        final saved =
            await NesoVerifiedPaymentRecorder.recordInstallmentPayment(
          capture: result,
          pendingInstallments: widget.pendingInstallments,
          modeLabel: widget.modeLabel,
          installmentsCountToPay: widget.installmentsCountToPay,
          amountUSD: _effectiveAmountUSD,
          amountVES: widget.amountVES,
          bcvRate: widget.bcvRate,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Cuota PayPal registrada (${result.orderId}).'),
            backgroundColor: Colors.green.shade700,
          ),
        );
        Navigator.pop(context, saved);
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Pago capturado pero falló guardar en Firestore: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      } finally {
        if (mounted) setState(() => _isSavingPayPal = false);
      }
      return;
    }

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => InstallmentPaymentDetailsScreen(
          pendingInstallments: widget.pendingInstallments,
          installmentsCountToPay: widget.installmentsCountToPay,
          amountUSD: _effectiveAmountUSD,
          amountVES: widget.amountVES,
          paymentMethodData: methodMap,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final discountRate =
        PaymentDiscountHelper.discountRateForMethod(_selectedFinalMethod);
    final hasDiscount = discountRate > 0;
    final displayUsd = _effectiveAmountUSD;

    return Scaffold(
      backgroundColor: NesoColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: NesoColors.primary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: const Text(
          'Checkout de Cuotas',
          style: TextStyle(
              color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: NesoColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: NesoColors.primary.withValues(alpha: 0.35)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Concepto:',
                          style: TextStyle(color: NesoColors.textMuted)),
                      Flexible(
                        child: Text(
                          widget.modeLabel,
                          textAlign: TextAlign.end,
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Monto a pagar (USD):',
                          style: TextStyle(color: NesoColors.textMuted)),
                      Text(
                        '\$${displayUsd.toStringAsFixed(2)} USD',
                        style: TextStyle(
                          color:
                              hasDiscount ? Colors.greenAccent : Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  if (hasDiscount) ...[
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Descuento ${(discountRate * 100).toStringAsFixed(0)}% aplicado:',
                          style: const TextStyle(
                              color: Colors.redAccent, fontSize: 12),
                        ),
                        Text(
                          'Antes: \$${widget.baseAmountUSD.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: NesoColors.textMuted,
                            fontSize: 12,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (widget.bcvRate > 0) ...[
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Tasa BCV:',
                            style: TextStyle(color: NesoColors.textMuted)),
                        Text(
                          'Bs. ${widget.bcvRate.toStringAsFixed(2)}',
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const Divider(color: Color(0xFF333333), height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total en bolívares:',
                            style: TextStyle(
                                color: NesoColors.primary,
                                fontWeight: FontWeight.bold)),
                        Text(
                          'Bs. ${widget.amountVES.toStringAsFixed(2)}',
                          style: const TextStyle(
                              color: NesoColors.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 16),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Elige con qué deseas pagar',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView(
                children: [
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
                        'holder': 'Compras NESO',
                        'document': 'V-30707210',
                        'accountNumber': '01720902769028808666',
                        'logo': 'assets/images/bancamiga.png',
                      },
                      {
                        'title': 'Transferencia - BBVA Provincial',
                        'type': 'Transferencia Bancaria',
                        'bank': 'BBVA Provincial',
                        'holder': 'Compras NESO',
                        'document': 'V-30707210',
                        'accountNumber': '01080046330100381495',
                        'logo': 'assets/images/bbva.png',
                      },
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildDirectLogoCard(
                    methodData: NesoPaymentConfig.paypalMethodData,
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
              ),
            ),
            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _selectedFinalMethod != null && !_isSavingPayPal
                      ? NesoColors.primary
                      : Colors.grey.shade800,
                  foregroundColor: _selectedFinalMethod != null && !_isSavingPayPal
                      ? Colors.black
                      : Colors.grey.shade500,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _selectedFinalMethod != null && !_isSavingPayPal
                    ? _handleContinuePressed
                    : null,
                child: _isSavingPayPal
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.black,
                          strokeWidth: 2.2,
                        ),
                      )
                    : const Text('Continuar con el Pago',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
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
            color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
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
    final bool containsSelected = subOptions.any((opt) {
      final m = opt as Map;
      return _selectedFinalMethod?['title'] == m['title'];
    });

    return Container(
      decoration: BoxDecoration(
        color: NesoColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color:
              containsSelected ? NesoColors.primary : const Color(0xFF2A2A2A),
          width: containsSelected ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: [
          ListTile(
            onTap: () {
              setState(() {
                _expandedCategory = isExpanded ? null : categoryKey;
              });
            },
            leading: Icon(icon,
                color: containsSelected
                    ? NesoColors.primary
                    : NesoColors.textMuted),
            title: Text(title,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14)),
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
                children: subOptions.map((subOpt) {
                  final mapOpt = Map.from(subOpt as Map);
                  final bool isSubSelected =
                      _selectedFinalMethod?['title'] == mapOpt['title'];
                  return InkWell(
                    onTap: () => setState(() => _selectedFinalMethod = mapOpt),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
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
                            child: Image.asset(mapOpt['logo'].toString(),
                                fit: BoxFit.contain),
                          ),
                          if (isSubSelected)
                            const Icon(Icons.check_circle_rounded,
                                color: NesoColors.primary, size: 20),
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

  Widget _buildDirectLogoCard({required Map methodData}) {
    final bool isSelected =
        _selectedFinalMethod?['title'] == methodData['title'];
    final badgeText = PaymentDiscountHelper.badgeTextForMethod(methodData);

    return Stack(
      children: [
        InkWell(
          onTap: () {
            setState(() {
              _selectedFinalMethod = methodData;
              _expandedCategory = null;
            });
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
                color:
                    isSelected ? NesoColors.primary : const Color(0xFF2A2A2A),
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SizedBox(
                  width: 130,
                  height: 40,
                  child: Image.asset(methodData['logo'].toString(),
                      fit: BoxFit.contain),
                ),
                if (isSelected)
                  const Icon(Icons.check_circle_rounded,
                      color: NesoColors.primary, size: 22),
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
