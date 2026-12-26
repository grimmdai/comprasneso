import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:comprasneso/core/config/neso_payment_config.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/models/product_model.dart';
import 'package:comprasneso/core/services/neso_paypal_service.dart';
import 'package:comprasneso/core/services/neso_verified_payment_recorder.dart';
import 'package:comprasneso/core/utils/payment_discount_helper.dart';
import 'package:comprasneso/core/utils/product_title_formatter.dart';
import 'package:comprasneso/features/payments/paypal_checkout_flow_screen.dart';
import 'package:comprasneso/features/wallet/data/bcv_rate_service.dart';
import 'contract_payment_details_screen.dart';

class ContractCheckoutScreen extends StatefulWidget {
  final Product product;
  final String variantLabel;
  final int installments;
  final double installmentAmount;
  final String paymentFrequency;
  final double amountUSD;
  final double amountVES;
  final double bcvRate;
  final List signatureStrokes;

  const ContractCheckoutScreen({
    super.key,
    required this.product,
    required this.variantLabel,
    required this.installments,
    required this.installmentAmount,
    required this.paymentFrequency,
    required this.amountUSD,
    required this.amountVES,
    required this.bcvRate,
    required this.signatureStrokes,
  });

  @override
  State<ContractCheckoutScreen> createState() => _ContractCheckoutScreenState();
}

class _ContractCheckoutScreenState extends State<ContractCheckoutScreen> {
  String? _expandedCategory;
  Map? _selectedFinalMethod;
  late double _activeBcvRate;
  bool _isSavingPayPal = false;

  @override
  void initState() {
    super.initState();
    _activeBcvRate = widget.bcvRate > 0 ? widget.bcvRate : 36.5;
    _refreshBcvRate();
  }

  Future<void> _refreshBcvRate() async {
    final latestRate = await BcvRateService.fetchBcvRate();
    if (!mounted || latestRate <= 0) return;
    setState(() => _activeBcvRate = latestRate);
  }

  bool get _isWalletSelected =>
      _selectedFinalMethod?['isWallet'] == true ||
      _selectedFinalMethod?['id'] == 'wallet_balance';

  double get _effectiveAmountUSD {
    if (_isWalletSelected) return widget.amountUSD;
    return PaymentDiscountHelper.calculateFinalUsdAmount(
      baseAmountUSD: widget.amountUSD,
      method: _selectedFinalMethod,
      installments: widget.installments,
      fullProductPriceUSD: widget.product.priceUSD,
    );
  }

  double get _effectiveInstallmentAmountUSD {
    if (widget.installments <= 0) return _effectiveAmountUSD;
    if (_isWalletSelected) return widget.installmentAmount;
    return PaymentDiscountHelper.calculateFinalUsdAmount(
      baseAmountUSD: widget.installmentAmount,
      method: _selectedFinalMethod,
      installments: widget.installments,
      fullProductPriceUSD: widget.product.priceUSD,
    );
  }

  Future<void> _handleContinue({
    required bool hasEnoughBalance,
    required double displayUsd,
    required double displayVes,
  }) async {
    if (_selectedFinalMethod == null || _isSavingPayPal) return;

    if (_isWalletSelected && !hasEnoughBalance) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Saldo insuficiente en tu wallet para este pago.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final methodMap = Map<String, dynamic>.from(_selectedFinalMethod!);

    if (methodMap['provider'] == 'paypal_checkout') {
      final result = await Navigator.push<PayPalCaptureResult>(
        context,
        MaterialPageRoute(
          builder: (_) => PayPalCheckoutFlowScreen(
            amountUSD: displayUsd,
            flowType: 'contract',
            description: 'Contrato: ${widget.product.name}',
            referenceId: widget.product.id,
          ),
        ),
      );
      if (!mounted || result == null || !result.verified) return;

      setState(() => _isSavingPayPal = true);
      try {
        final saved = await NesoVerifiedPaymentRecorder.recordContractPayment(
          capture: result,
          productId: widget.product.id,
          productName: widget.product.name,
          variantLabel: widget.variantLabel,
          installments: widget.installments,
          installmentAmount: _effectiveInstallmentAmountUSD,
          paymentFrequency: widget.paymentFrequency,
          amountUSD: displayUsd,
          amountVES: displayVes,
          bcvRate: _activeBcvRate,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Contrato PayPal registrado (${result.orderId}).'),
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
        builder: (_) => ContractPaymentDetailsScreen(
          product: widget.product,
          variantLabel: widget.variantLabel,
          installments: widget.installments,
          installmentAmount: _effectiveInstallmentAmountUSD,
          paymentFrequency: widget.paymentFrequency,
          amountUSD: displayUsd,
          amountVES: displayVes,
          bcvRate: _activeBcvRate,
          paymentMethodData: methodMap,
          signatureStrokes: widget.signatureStrokes,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final planLabel = widget.installments == 0
        ? 'Contado (Pago único)'
        : 'Cuota 1 de ${widget.installments} (${widget.paymentFrequency})';

    final discountRate = _isWalletSelected
        ? 0.0
        : PaymentDiscountHelper.discountRateForMethod(_selectedFinalMethod);
    final hasDiscount = discountRate > 0;
    final displayUsd = _effectiveAmountUSD;
    final displayVes = displayUsd * _activeBcvRate;
    final formattedEquipment = ProductTitleFormatter.formatModelAndVariant(
      widget.product.name,
      widget.variantLabel,
      separator: '•',
    );

    return Scaffold(
      backgroundColor: NesoColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: NesoColors.primary,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: const Text(
          'Pago del Contrato',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: user != null
            ? FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .snapshots()
            : const Stream.empty(),
        builder: (context, snapshot) {
          final userData = snapshot.hasData && snapshot.data!.exists
              ? (snapshot.data!.data() as Map<String, dynamic>)
              : <String, dynamic>{};
          final double walletBalance = (userData['balance'] ?? 0.0).toDouble();
          final bool hasEnoughBalance = walletBalance >= displayUsd;
          final bool canContinue = _selectedFinalMethod != null &&
              !_isSavingPayPal &&
              (!_isWalletSelected || hasEnoughBalance);

          return Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 104),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: NesoColors.primary.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Equipo:',
                                    style:
                                        TextStyle(color: NesoColors.textMuted),
                                  ),
                                  Flexible(
                                    child: Text(
                                      formattedEquipment,
                                      textAlign: TextAlign.end,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Modalidad:',
                                    style:
                                        TextStyle(color: NesoColors.textMuted),
                                  ),
                                  Text(
                                    planLabel,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Monto a pagar hoy (USD):',
                                    style:
                                        TextStyle(color: NesoColors.textMuted),
                                  ),
                                  Text(
                                    '\$${displayUsd.toStringAsFixed(2)} USD',
                                    style: TextStyle(
                                      color: hasDiscount
                                          ? Colors.greenAccent
                                          : Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              if (hasDiscount) ...[
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Descuento ${(discountRate * 100).toStringAsFixed(0)}% aplicado:',
                                      style: const TextStyle(
                                        color: Colors.redAccent,
                                        fontSize: 12,
                                      ),
                                    ),
                                    Text(
                                      'Antes: \$${widget.amountUSD.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        color: NesoColors.textMuted,
                                        fontSize: 12,
                                        decoration: TextDecoration.lineThrough,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Tasa BCV:',
                                    style:
                                        TextStyle(color: NesoColors.textMuted),
                                  ),
                                  Text(
                                    'Bs. ${_activeBcvRate.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(
                                color: Color(0xFF333333),
                                height: 20,
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Total en bolívares:',
                                    style: TextStyle(
                                      color: NesoColors.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    'Bs. ${displayVes.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      color: NesoColors.primary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Elige con qué deseas pagar',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildWalletCard(
                      walletBalance: walletBalance,
                      requiredAmountUSD: displayUsd,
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
                          onPressed: _selectedFinalMethod == null || _isSavingPayPal
                              ? null
                              : () => _handleContinue(
                                    hasEnoughBalance: hasEnoughBalance,
                                    displayUsd: displayUsd,
                                    displayVes: displayVes,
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
                                  'Continuar con el Pago',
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
      ),
    );
  }

  Widget _buildWalletCard({
    required double walletBalance,
    required double requiredAmountUSD,
  }) {
    final bool hasEnough = walletBalance >= requiredAmountUSD;

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: InkWell(
          onTap: () {
            setState(() {
              _expandedCategory = null;
              _selectedFinalMethod = {
                'id': 'wallet_balance',
                'title': 'Saldo Wallet NESO',
                'type': 'Wallet',
                'bank': 'Saldo Wallet NESO',
                'isWallet': true,
              };
            });
          },
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: _isWalletSelected
                  ? NesoColors.primary.withValues(alpha: 0.16)
                  : Colors.black.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _isWalletSelected
                    ? NesoColors.primary
                    : const Color(0xFF2A2A2A).withValues(alpha: 0.6),
                width: _isWalletSelected ? 1.5 : 1.2,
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
                              'Disponible: \$${walletBalance.toStringAsFixed(2)} USD',
                              style: TextStyle(
                                color: hasEnough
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
                if (_isWalletSelected)
                  const Icon(
                    Icons.check_circle_rounded,
                    color: NesoColors.primary,
                    size: 22,
                  ),
              ],
            ),
          ),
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
          topRight: Radius.circular(14),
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
    required List<dynamic> subOptions,
  }) {
    final bool isExpanded = _expandedCategory == categoryKey;
    final bool containsSelected = subOptions.any(
      (opt) => _selectedFinalMethod?['title'] == opt['title'],
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: containsSelected
                  ? NesoColors.primary
                  : const Color(0xFF2A2A2A).withValues(alpha: 0.6),
              width: containsSelected ? 1.5 : 1.2,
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
                leading: Icon(
                  icon,
                  color: containsSelected
                      ? NesoColors.primary
                      : NesoColors.textMuted,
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
                Divider(
                  color: const Color(0xFF2A2A2A).withValues(alpha: 0.8),
                  height: 1,
                ),
                Padding(
                  padding: const EdgeInsets.all(10.0),
                  child: Column(
                    children: subOptions.map<Widget>((subOpt) {
                      final mapOpt = Map<String, dynamic>.from(subOpt as Map);
                      final bool isSubSelected =
                          _selectedFinalMethod?['title'] == mapOpt['title'];
                      return InkWell(
                        onTap: () =>
                            setState(() => _selectedFinalMethod = mapOpt),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isSubSelected
                                ? NesoColors.primary.withValues(alpha: 0.18)
                                : Colors.black.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isSubSelected
                                  ? NesoColors.primary
                                  : const Color(0xFF2A2A2A)
                                      .withValues(alpha: 0.5),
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
        ),
      ),
    );
  }

  Widget _buildDirectLogoCard({required Map methodData}) {
    final bool isSelected =
        _selectedFinalMethod?['title'] == methodData['title'];
    final badgeText = PaymentDiscountHelper.badgeTextForMethod(methodData);

    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: InkWell(
              onTap: () {
                setState(() {
                  _selectedFinalMethod = methodData;
                  _expandedCategory = null;
                });
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? NesoColors.primary.withValues(alpha: 0.16)
                      : Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected
                        ? NesoColors.primary
                        : const Color(0xFF2A2A2A).withValues(alpha: 0.6),
                    width: isSelected ? 1.5 : 1.2,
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
