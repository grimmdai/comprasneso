// contract_payment_details_screen.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:comprasneso/core/constants/app_colors.dart';
import 'package:comprasneso/core/models/product_model.dart';
import 'contract_payment_details_controller.dart';
import 'widgets/contract_payment_info_card.dart';
import 'widgets/contract_payment_timer_app_bar.dart';
import 'widgets/contract_shipping_address_selector.dart';

class ContractPaymentDetailsScreen extends StatefulWidget {
  final Product product;
  final String variantLabel;
  final int installments;
  final double installmentAmount;
  final String paymentFrequency;
  final double amountUSD;
  final double amountVES;
  final double bcvRate;
  final Map paymentMethodData;
  final List signatureStrokes;

  const ContractPaymentDetailsScreen({
    super.key,
    required this.product,
    required this.variantLabel,
    required this.installments,
    required this.installmentAmount,
    required this.paymentFrequency,
    required this.amountUSD,
    required this.amountVES,
    required this.bcvRate,
    required this.paymentMethodData,
    required this.signatureStrokes,
  });

  @override
  State<ContractPaymentDetailsScreen> createState() =>
      _ContractPaymentDetailsScreenState();
}

class _ContractPaymentDetailsScreenState
    extends State<ContractPaymentDetailsScreen> {
  final ContractPaymentDetailsController _controller =
      ContractPaymentDetailsController();
  final TextEditingController _referenceController = TextEditingController();
  final ValueNotifier<String> _timerNotifier = ValueNotifier<String>('15:00');
  late final String _uid;

  bool get _isWalletPayment =>
      widget.paymentMethodData['isWallet'] == true ||
      widget.paymentMethodData['id'] == 'wallet_balance';

  @override
  void initState() {
    super.initState();
    _uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    _timerNotifier.value = _controller.formatTime();
    _referenceController.addListener(() {
      if (mounted) setState(() {});
    });
    _controller.startTimer(
      onTick: () {
        if (mounted) {
          _timerNotifier.value = _controller.formatTime();
        }
      },
      onExpired: () {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('El tiempo para realizar el pago ha expirado.'),
              backgroundColor: Colors.redAccent,
            ),
          );
          Navigator.pop(context);
        }
      },
    );
  }

  @override
  void dispose() {
    _controller.cancelTimer();
    _timerNotifier.dispose();
    _referenceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canSubmit = _controller.canSubmit(
      _referenceController.text,
      paidWithWallet: _isWalletPayment,
    );
    final summary = _controller.selectedAddressData != null
        ? _controller.formatAddressSummary(_controller.selectedAddressData!)
        : '';

    return Scaffold(
      backgroundColor: NesoColors.background,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: ValueListenableBuilder<String>(
          valueListenable: _timerNotifier,
          builder: (context, timeText, _) {
            return ContractPaymentTimerAppBar(
              formattedTime: timeText,
              onCancelConfirmed: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
            );
          },
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Dirección de Envío *',
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            ContractShippingAddressSelector(
              userId: _uid,
              selectedAddressId: _controller.selectedAddressId,
              selectedAddressData: _controller.selectedAddressData,
              formattedSummary: summary,
              onAddressSelected: (addressMap) {
                setState(() {
                  _controller.selectedAddressId = addressMap['id']?.toString();
                  _controller.selectedAddressData = addressMap;
                });
              },
            ),
            const SizedBox(height: 20),
            ContractPaymentInfoCard(
              paymentMethodData: widget.paymentMethodData,
              amountUSD: widget.amountUSD,
              amountVES: widget.amountVES,
              referenceController: _referenceController,
              receiptImageBytes: _controller.receiptImageBytes,
              onPickReceiptImage: () => _controller.pickReceiptImage(
                () {
                  if (mounted) setState(() {});
                },
              ),
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      canSubmit ? NesoColors.primary : Colors.grey.shade800,
                  foregroundColor:
                      canSubmit ? Colors.black : Colors.grey.shade500,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: canSubmit
                    ? () => _controller.submitOrder(
                          context: context,
                          product: widget.product,
                          variantLabel: widget.variantLabel,
                          installments: widget.installments,
                          installmentAmount: widget.installmentAmount,
                          paymentFrequency: widget.paymentFrequency,
                          amountUSD: widget.amountUSD,
                          amountVES: widget.amountVES,
                          bcvRate: widget.bcvRate,
                          paymentMethodData: widget.paymentMethodData,
                          signatureStrokes: widget.signatureStrokes,
                          reference: _referenceController.text,
                          onStateChanged: () {
                            if (mounted) setState(() {});
                          },
                        )
                    : null,
                child: _controller.isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.black,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        _isWalletPayment
                            ? 'Confirmar y Pagar con Wallet'
                            : 'Pago Realizado y Reportado',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
