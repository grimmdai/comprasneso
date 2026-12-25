import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:comprasneso/core/config/neso_payment_config.dart';

class PayPalCreatedOrder {
  final String orderId;
  final String status;
  final String? approveUrl;

  const PayPalCreatedOrder({
    required this.orderId,
    required this.status,
    required this.approveUrl,
  });
}

class PayPalCaptureResult {
  final String orderId;
  final String status;
  final String? captureId;
  final double? amount;
  final String? currency;
  final bool verified;

  const PayPalCaptureResult({
    required this.orderId,
    required this.status,
    required this.captureId,
    required this.amount,
    required this.currency,
    required this.verified,
  });
}

class NesoPayPalService {
  static Future<PayPalCreatedOrder> createOrder({
    required double amountUSD,
    required String flowType,
    required String description,
    String referenceId = '',
  }) async {
    final uri = Uri.parse(NesoPaymentConfig.createOrderEndpoint);
    final res = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'amountUSD': amountUSD,
        'currency': 'USD',
        'flowType': flowType,
        'description': description,
        'referenceId': referenceId,
      }),
    );

    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception(body['error']?.toString() ?? 'Error al crear orden PayPal.');
    }

    return PayPalCreatedOrder(
      orderId: body['orderId'].toString(),
      status: body['status']?.toString() ?? 'CREATED',
      approveUrl: body['approveUrl']?.toString(),
    );
  }

  static Future<PayPalCaptureResult> captureOrder({
    required String orderId,
    double? expectedAmountUSD,
  }) async {
    final uri = Uri.parse(NesoPaymentConfig.captureOrderEndpoint);
    final res = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'orderId': orderId,
        if (expectedAmountUSD != null) 'expectedAmountUSD': expectedAmountUSD,
      }),
    );

    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception(body['error']?.toString() ?? 'Error al capturar orden PayPal.');
    }

    return PayPalCaptureResult(
      orderId: body['orderId'].toString(),
      status: body['status']?.toString() ?? 'UNKNOWN',
      captureId: body['captureId']?.toString(),
      amount: (body['amount'] as num?)?.toDouble(),
      currency: body['currency']?.toString(),
      verified: body['verified'] == true,
    );
  }
}
