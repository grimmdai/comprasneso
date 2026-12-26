import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/services/neso_paypal_service.dart';
import 'package:comprasneso/core/services/neso_verified_payment_recorder.dart';
import 'package:comprasneso/core/utils/payment_discount_helper.dart';
import 'package:comprasneso/features/payments/paypal_checkout_flow_screen.dart';
import '../../wallet/data/bcv_rate_service.dart';
import 'game_payment_details_screen.dart';
import 'widgets/checkout_order_summary_card.dart';
import 'widgets/checkout_payment_methods_section.dart';

class RechargeCheckoutScreen extends StatefulWidget {
  final String serviceName;
  final String packageTitle;
  final double amountUSD;

  const RechargeCheckoutScreen({
    super.key,
    required this.serviceName,
    required this.packageTitle,
    required this.amountUSD,
  });

  @override
  State<RechargeCheckoutScreen> createState() => _RechargeCheckoutScreenState();
}

class _RechargeCheckoutScreenState extends State<RechargeCheckoutScreen> {
  Map<String, dynamic>? _selectedMethod;
  bool _isSavingPayPal = false;

  bool get _isWalletSelected =>
      _selectedMethod?['isWallet'] == true ||
      _selectedMethod?['id'] == 'wallet_balance';

  double get _effectiveUsdAmount {
    if (_selectedMethod == null || _isWalletSelected) return widget.amountUSD;
    return PaymentDiscountHelper.calculateFinalUsdAmount(
      baseAmountUSD: widget.amountUSD,
      method: _selectedMethod,
      installments: 0,
    );
  }

  Future<void> _handleContinue({
    required bool hasEnoughBalance,
    required double amountVES,
    required double bcvRate,
  }) async {
    if (_selectedMethod == null || _isSavingPayPal) return;

    if (_isWalletSelected && !hasEnoughBalance) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Saldo insuficiente en tu wallet para este paquete.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final methodMap = Map<String, dynamic>.from(_selectedMethod!);

    if (methodMap['provider'] == 'paypal_checkout') {
      final result = await Navigator.push<PayPalCaptureResult>(
        context,
        MaterialPageRoute(
          builder: (_) => PayPalCheckoutFlowScreen(
            amountUSD: _effectiveUsdAmount,
            flowType: 'recharge',
            description: '${widget.serviceName} - ${widget.packageTitle}',
          ),
        ),
      );
      if (!mounted || result == null || !result.verified) return;

      setState(() => _isSavingPayPal = true);
      try {
        final saved = await NesoVerifiedPaymentRecorder.recordRecharge(
          capture: result,
          serviceName: widget.serviceName,
          packageTitle: widget.packageTitle,
          amountUSD: _effectiveUsdAmount,
          amountVES: amountVES,
          bcvRate: bcvRate,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Recarga PayPal registrada (${result.orderId}).'),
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
        builder: (context) => GamePaymentDetailsScreen(
          serviceName: widget.serviceName,
          packageTitle: widget.packageTitle,
          amountUSD: _effectiveUsdAmount,
          amountVES: amountVES,
          bcvRate: bcvRate,
          paymentMethodData: methodMap,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: NesoColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Checkout de Recarga',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: FutureBuilder<double>(
        future: BcvRateService.fetchBcvRate(),
        builder: (context, bcvSnapshot) {
          final double bcvRate = bcvSnapshot.data ?? 36.5;
          final double amountVES = _effectiveUsdAmount * bcvRate;

          return StreamBuilder<DocumentSnapshot>(
            stream: user != null
                ? FirebaseFirestore.instance
                    .collection('users')
                    .doc(user.uid)
                    .snapshots()
                : const Stream.empty(),
            builder: (context, userSnapshot) {
              final userData = userSnapshot.hasData && userSnapshot.data!.exists
                  ? (userSnapshot.data!.data() as Map<String, dynamic>)
                  : <String, dynamic>{};
              final double walletBalance =
                  (userData['balance'] ?? 0.0).toDouble();
              final bool hasEnoughBalance = walletBalance >= _effectiveUsdAmount;
              final bool canContinue = _selectedMethod != null &&
                  !_isSavingPayPal &&
                  (!_isWalletSelected || hasEnoughBalance);

              return Stack(
                children: [
                  SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 104),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CheckoutOrderSummaryCard(
                          serviceName: widget.serviceName,
                          packageTitle: widget.packageTitle,
                          amountUSD: _effectiveUsdAmount,
                          amountVES: amountVES,
                        ),
                        const SizedBox(height: 24),
                        CheckoutPaymentMethodsSection(
                          selectedExternalMethod: _selectedMethod,
                          walletBalance: walletBalance,
                          requiredAmountUSD: _effectiveUsdAmount,
                          onExternalMethodSelected: (method) {
                            setState(
                              () => _selectedMethod =
                                  Map<String, dynamic>.from(method),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: ClipRect(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            border: Border(
                              top: BorderSide(
                                color: Colors.white.withValues(alpha: 0.12),
                              ),
                            ),
                          ),
                          child: SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: canContinue
                                    ? NesoColors.primary
                                    : Colors.grey.shade800,
                                foregroundColor: canContinue
                                    ? Colors.black
                                    : Colors.grey.shade500,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: _selectedMethod == null || _isSavingPayPal
                                  ? null
                                  : () => _handleContinue(
                                        hasEnoughBalance: hasEnoughBalance,
                                        amountVES: amountVES,
                                        bcvRate: bcvRate,
                                      ),
                              child: _isSavingPayPal
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        color: Colors.black,
                                        strokeWidth: 2.2,
                                      ),
                                    )
                                  : const Text(
                                      'Continuar',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
