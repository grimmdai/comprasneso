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
  static Uri _buildUri(String endpoint, String fallbackPath) {
    final trimmed = endpoint.trim();
    if (trimmed.endsWith(fallbackPath)) {
      return Uri.parse(trimmed);
    }
    final normalizedBase =
        trimmed.endsWith('/') ? trimmed.substring(0, trimmed.length - 1) : trimmed;
    if (normalizedBase.endsWith('/paypal')) {
      return Uri.parse('$normalizedBase$fallbackPath');
    }
    return Uri.parse('$normalizedBase/paypal$fallbackPath');
  }

  static Map<String, dynamic> _decodeJsonSafe(http.Response res) {
    final raw = res.body.trim();
    if (raw.isEmpty) {
      return <String, dynamic>{};
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return <String, dynamic>{'error': raw};
    } catch (_) {
      return <String, dynamic>{'error': raw};
    }
  }

  static Future<PayPalCreatedOrder> createOrder({
    required double amountUSD,
    required String flowType,
    required String description,
    String referenceId = '',
  }) async {
    final uri = _buildUri(
      NesoPaymentConfig.createOrderEndpoint,
      '/create-order',
    );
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

    final body = _decodeJsonSafe(res);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      final detail = body['error']?.toString() ?? 'Error al crear orden PayPal.';
      throw Exception('HTTP ${res.statusCode} en $uri: $detail');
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
    final uri = _buildUri(
      NesoPaymentConfig.captureOrderEndpoint,
      '/capture-order',
    );
    final res = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'orderId': orderId,
        if (expectedAmountUSD != null) 'expectedAmountUSD': expectedAmountUSD,
      }),
    );

    final body = _decodeJsonSafe(res);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      final detail =
          body['error']?.toString() ?? 'Error al capturar orden PayPal.';
      throw Exception('HTTP ${res.statusCode} en $uri: $detail');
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
