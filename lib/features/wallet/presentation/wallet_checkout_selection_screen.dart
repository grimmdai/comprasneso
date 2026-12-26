import 'package:flutter/material.dart';
import 'package:comprasneso/core/config/neso_payment_config.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/services/neso_paypal_service.dart';
import 'package:comprasneso/core/services/neso_verified_payment_recorder.dart';
import 'package:comprasneso/features/payments/paypal_checkout_flow_screen.dart';
import 'wallet_payment_details_screen.dart';

class WalletCheckoutSelectionScreen extends StatefulWidget {
  final double amountUSD;
  final double amountVES;
  final double bcvRate;

  const WalletCheckoutSelectionScreen({
    super.key,
    required this.amountUSD,
    required this.amountVES,
    required this.bcvRate,
  });

  @override
  State<WalletCheckoutSelectionScreen> createState() =>
      _WalletCheckoutSelectionScreenState();
}

class _WalletCheckoutSelectionScreenState
    extends State<WalletCheckoutSelectionScreen> {
  final List> _paymentMethods = [
    {
      'title': 'Pago Móvil - Bancamiga',
      'type': 'Pago Móvil',
      'bank': 'Bancamiga',
      'document': 'V-30707210',
      'phone': '04220578616',
      'icon': Icons.phone_android_rounded,
    },
    {
      'title': 'Pago Móvil - BBVA Provincial',
      'type': 'Pago Móvil',
      'bank': 'BBVA Provincial',
      'document': 'V-30707210',
      'phone': '04220578616',
      'icon': Icons.phone_android_rounded,
    },
    {
      'title': 'Transferencia - Bancamiga',
      'type': 'Transferencia Bancaria',
      'bank': 'Bancamiga',
      'holder': 'Compras NESO',
      'document': 'V-30707210',
      'accountNumber': '01720902769028808666',
      'icon': Icons.account_balance_rounded,
    },
    {
      'title': 'Transferencia - BBVA Provincial',
      'type': 'Transferencia Bancaria',
      'bank': 'BBVA Provincial',
      'holder': 'Compras NESO',
      'document': 'V-30707210',
      'accountNumber': '01080046330100381495',
      'icon': Icons.account_balance_rounded,
    },
    {
      ...NesoPaymentConfig.paypalMethodData,
      'icon': Icons.payment_rounded,
    },
    {
      'title': 'Binance Pay / USDT',
      'type': 'Criptomonedas',
      'bank': 'Binance',
      'email': 'grimmsstore@gmail.com',
      'binanceId': '819724786',
      'icon': Icons.currency_bitcoin_rounded,
    },
    {
      'title': 'Airtm',
      'type': 'Plataforma Internacional',
      'bank': 'Airtm',
      'link': 'airtm.me/grimm0809',
      'icon': Icons.wallet_rounded,
    },
  ];

  Map<String, dynamic>? _selectedMethod;
  bool _isSavingPayPal = false;

  Future<void> _handleContinuePressed() async {
    if (_selectedMethod == null || _isSavingPayPal) return;
    final methodMap = Map<String, dynamic>.from(_selectedMethod!);

    if (methodMap['provider'] == 'paypal_checkout') {
      final result = await Navigator.push<PayPalCaptureResult>(
        context,
        MaterialPageRoute(
          builder: (_) => PayPalCheckoutFlowScreen(
            amountUSD: widget.amountUSD,
            flowType: 'wallet_topup',
            description: 'Recarga Wallet NESO',
          ),
        ),
      );
      if (!mounted || result == null || !result.verified) return;

      setState(() => _isSavingPayPal = true);
      try {
        final saved = await NesoVerifiedPaymentRecorder.recordWalletTopup(
          capture: result,
          amountUSD: widget.amountUSD,
          amountVES: widget.amountVES,
          bcvRate: widget.bcvRate,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Recarga PayPal acreditada (${result.orderId}).',
            ),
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
        builder: (context) => WalletPaymentDetailsScreen(
          amountUSD: widget.amountUSD,
          amountVES: widget.amountVES,
          paymentMethodData: methodMap,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
          'Seleccionar Método de Pago',
          style: TextStyle(
              color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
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
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: NesoColors.primary.withValues(alpha: 0.3)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Monto a Recargar:',
                          style: TextStyle(color: NesoColors.textMuted)),
                      Text('\$${widget.amountUSD.toStringAsFixed(2)}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Tasa BCV:',
                          style: TextStyle(color: NesoColors.textMuted)),
                      Text('Bs. ${widget.bcvRate.toStringAsFixed(2)}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const Divider(color: Color(0xFF333333), height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total a pagar:',
                          style: TextStyle(
                              color: NesoColors.primary,
                              fontWeight: FontWeight.bold)),
                      Text('Bs. ${widget.amountVES.toStringAsFixed(2)}',
                          style: const TextStyle(
                              color: NesoColors.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 16)),
                    ],
                  ),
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
              child: ListView.builder(
                itemCount: _paymentMethods.length,
                itemBuilder: (context, index) {
                  final method = _paymentMethods[index];
                  final bool isSelected = _selectedMethod == method;

                  return InkWell(
                    onTap: () => setState(() => _selectedMethod = method),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? NesoColors.primary.withValues(alpha: 0.15)
                            : NesoColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected
                              ? NesoColors.primary
                              : const Color(0xFF2A2A2A),
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(method['icon'] as IconData,
                              color: isSelected
                                  ? NesoColors.primary
                                  : NesoColors.textMuted,
                              size: 24),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(method['title'].toString(),
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14)),
                                const SizedBox(height: 2),
                                Text(method['type'].toString(),
                                    style: const TextStyle(
                                        color: NesoColors.textMuted,
                                        fontSize: 11)),
                              ],
                            ),
                          ),
                          if (isSelected)
                            const Icon(Icons.check_circle_rounded,
                                color: NesoColors.primary, size: 22),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _selectedMethod != null && !_isSavingPayPal
                      ? NesoColors.primary
                      : Colors.grey.shade800,
                  foregroundColor: _selectedMethod != null && !_isSavingPayPal
                      ? Colors.black
                      : Colors.grey.shade500,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _selectedMethod != null && !_isSavingPayPal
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
}
