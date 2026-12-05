import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:comprasneso/core/models/product_model.dart';
import 'package:comprasneso/core/utils/product_title_formatter.dart';
import '../data/catalog_service.dart';
import 'contract_waiting_screen.dart';

class ContractPaymentDetailsController {
  final CatalogService _catalogService = CatalogService();

  Timer? _timer;
  int remainingSeconds = 900;
  Uint8List? receiptImageBytes;
  bool isSubmitting = false;

  String? selectedAddressId;
  Map<String, dynamic>? selectedAddressData;

  void startTimer({
    required VoidCallback onTick,
    required VoidCallback onExpired,
  }) {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (remainingSeconds > 0) {
        remainingSeconds--;
        onTick();
      } else {
        timer.cancel();
        onExpired();
      }
    });
  }

  void cancelTimer() {
    _timer?.cancel();
  }

  String formatTime() {
    final minutes = remainingSeconds ~/ 60;
    final secs = remainingSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  String formatAddressSummary(Map<String, dynamic> data) {
    final type = (data['type'] ?? 'Oficina Zoom').toString();
    final title = (data['title'] ?? 'Dirección').toString();
    final recipientName = (data['recipientName'] ?? '').toString();
    final recipientPhone = (data['recipientPhone'] ?? '').toString();
    final state = (data['state'] ?? '').toString();
    final city = (data['city'] ?? '').toString();
    final agencyCode = (data['agencyCode'] ?? '').toString();
    final streetAddress = (data['streetAddress'] ?? '').toString();
    final reference = (data['reference'] ?? '').toString();

    final location = type == 'Oficina Zoom'
        ? 'Agencia: ${agencyCode.isNotEmpty ? agencyCode : 'N/A'} · $city, $state'
        : '$streetAddress, $city, $state${reference.isNotEmpty ? ' (Ref: $reference)' : ''}';

    final receiver = recipientName.isNotEmpty
        ? ' · Recibe: $recipientName${recipientPhone.isNotEmpty ? ' ($recipientPhone)' : ''}'
        : '';

    return '[$type - $title] $location$receiver';
  }

  Future<void> pickReceiptImage(VoidCallback onUpdated) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 65,
    );
    if (pickedFile != null) {
      receiptImageBytes = await pickedFile.readAsBytes();
      onUpdated();
    }
  }

  bool get hasShippingAddress =>
      selectedAddressId != null && selectedAddressData != null;

  bool canSubmit(String referenceText, {required bool paidWithWallet}) {
    if (isSubmitting || !hasShippingAddress) return false;
    if (paidWithWallet) return true;
    return referenceText.trim().isNotEmpty && receiptImageBytes != null;
  }

  Future<void> submitOrder({
    required BuildContext context,
    required Product product,
    required String variantLabel,
    required int installments,
    required double installmentAmount,
    required String paymentFrequency,
    required double amountUSD,
    required double amountVES,
    required double bcvRate,
    required Map paymentMethodData,
    required List signatureStrokes,
    required String reference,
    required VoidCallback onStateChanged,
  }) async {
    if (!hasShippingAddress) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Debes seleccionar una dirección de envío antes de reportar el pago.',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final bool paidWithWallet = paymentMethodData['isWallet'] == true ||
        paymentMethodData['id'] == 'wallet_balance';

    isSubmitting = true;
    onStateChanged();

    final orderId = await _catalogService.createContractOrder(
      product: product,
      variantLabel: variantLabel,
      installments: installments,
      installmentAmountUSD: installmentAmount,
      paymentFrequency: paymentFrequency,
      amountUSD: amountUSD,
      amountVES: amountVES,
      bcvRate: bcvRate,
      paymentMethod: paidWithWallet
          ? 'Saldo Wallet NESO'
          : (paymentMethodData['title'] ?? paymentMethodData['bank']).toString(),
      reference: paidWithWallet ? 'WALLET-DIRECTO' : reference,
      receiptImageBytes: paidWithWallet ? null : receiptImageBytes,
      signatureStrokes: signatureStrokes,
      shippingAddress: selectedAddressData!,
      shippingAddressSummary: formatAddressSummary(selectedAddressData!),
      paidWithWallet: paidWithWallet,
    );

    isSubmitting = false;
    onStateChanged();

    if (!context.mounted) return;

    if (orderId != null) {
      _timer?.cancel();
      final displayProductName = ProductTitleFormatter.formatModelAndVariant(
        product.name,
        variantLabel,
        separator: '•',
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ContractWaitingScreen(
            contractOrderId: orderId,
            productName: displayProductName,
            amountUSD: amountUSD,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Error al registrar el contrato y pago. Verifica tu saldo o intenta de nuevo.',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }
}
