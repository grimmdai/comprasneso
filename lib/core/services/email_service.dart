import 'dart:convert';
import 'package:http/http.dart' as http;

class EmailService {
  static const String _serviceId = 'service_2h6yka7';
  static const String _publicKey = 'qbOEGrSbKnwAxqsfo';
  static const String _apiUrl = 'https://api.emailjs.com/api/v1.0/email/send';

  // Plantilla unificada para avisos administrativos (Wallet, Videojuegos y Contratos)
  static const String _adminNotificationTemplateId = 'template_zzwm51y';

  // Plantilla exclusiva para códigos OTP a los clientes
  static const String _otpTemplateId = 'template_rjww8xh';

  /// 1. Envía el código OTP al correo del usuario
  static Future<bool> sendOtpEmail({
    required String clientEmail,
    required String otpCode,
    required String clientName,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          'origin': 'http://localhost',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'service_id': _serviceId,
          'template_id': _otpTemplateId,
          'user_id': _publicKey,
          'template_params': {
            'to_email': clientEmail,
            'client_name': clientName.isNotEmpty ? clientName : 'Cliente NESO',
            'otp_code': otpCode,
          },
        }),
      );
      return response.statusCode == 200;
    } catch (e) {
      print('❌ Error al enviar OTP: $e');
      return false;
    }
  }

  /// 2. Notifica al Administrador sobre una recarga de Wallet
  static Future<void> sendWalletRechargeNotification({
    required String clientName,
    required String clientEmail,
    required double amountUSD,
    required double amountVES,
    required String paymentMethod,
    required String reference,
  }) async {
    await _sendEmail(
      templateId: _adminNotificationTemplateId,
      templateParams: {
        'to_email': 'clientesneso@gmail.com',
        'subject_title': '💰 NESO — Nueva Recarga de Billetera',
        'client_name': clientName,
        'client_email': clientEmail,
        'details': 'Recarga directa de saldo a la billetera digital.',
        'amount_usd': amountUSD.toStringAsFixed(2),
        'amount_ves': amountVES.toStringAsFixed(2),
        'payment_method': paymentMethod,
        'reference': reference,
      },
    );
  }

  static Future<void> sendRechargeNotification({
    required String clientName,
    required String clientEmail,
    required double amountUSD,
    required double amountVES,
    required String paymentMethod,
    required String reference,
  }) async {
    await sendWalletRechargeNotification(
      clientName: clientName,
      clientEmail: clientEmail,
      amountUSD: amountUSD,
      amountVES: amountVES,
      paymentMethod: paymentMethod,
      reference: reference,
    );
  }

  /// 3. Notifica al Administrador sobre una recarga de Videojuegos (Empaquetado limpio en details)
  static Future<void> sendGameRechargeNotification({
    required String clientName,
    required String clientEmail,
    required String serviceName,
    required String packageTitle,
    required double amountUSD,
    required double amountVES,
    required String paymentMethod,
    required String reference,
    required Map<String, dynamic> gamingAccount,
  }) async {
    final detailsText = 'Paquete: $packageTitle\n'
        'Juego: ${gamingAccount['game'] ?? serviceName}\n'
        'Alias/Perfil: ${gamingAccount['nickname'] ?? 'N/A'}\n'
        'ID/Usuario: ${gamingAccount['identifier'] ?? 'N/A'}\n'
        'Correo Cuenta: ${gamingAccount['email'] ?? 'No aplica'}\n'
        'Contraseña: ${gamingAccount['password'] ?? 'No aplica'}';

    await _sendEmail(
      templateId: _adminNotificationTemplateId,
      templateParams: {
        'to_email': 'clientesneso@gmail.com',
        'subject_title': '🎮 NESO — Nueva Orden de Videojuego: $serviceName',
        'client_name': clientName,
        'client_email': clientEmail,
        'details': detailsText,
        'amount_usd': amountUSD.toStringAsFixed(2),
        'amount_ves': amountVES.toStringAsFixed(2),
        'payment_method': paymentMethod,
        'reference': reference,
      },
    );
  }

  /// 4. Notifica al Administrador sobre un nuevo Contrato / Dispositivo
  static Future<void> sendContractNotification({
    required String clientName,
    required String clientEmail,
    required String productName,
    required String variantLabel,
    required int installments,
    required double installmentAmountUSD,
    required double totalPriceUSD,
    required String paymentFrequency,
    required double amountUSD,
    required double amountVES,
    required String paymentMethod,
    required String reference,
    Map<String, dynamic>? shippingAddress,
    String? shippingAddressSummary,
  }) async {
    final planText = installments <= 0
        ? 'Contado (Pago único)'
        : '$installments cuotas ($paymentFrequency) · Cuota aprox.: \$${installmentAmountUSD.toStringAsFixed(2)} USD';

    final addrType = (shippingAddress?['type'] ?? '').toString();
    final addrTitle = (shippingAddress?['title'] ?? '').toString();
    final recipientName = (shippingAddress?['recipientName'] ?? '').toString();
    final recipientPhone = (shippingAddress?['recipientPhone'] ?? '').toString();
    final state = (shippingAddress?['state'] ?? '').toString();
    final city = (shippingAddress?['city'] ?? '').toString();
    final agencyCode = (shippingAddress?['agencyCode'] ?? '').toString();
    final streetAddress = (shippingAddress?['streetAddress'] ?? '').toString();
    final addrRef = (shippingAddress?['reference'] ?? '').toString();

    final addressBlock = shippingAddress != null && shippingAddress.isNotEmpty
        ? 'Modalidad de Envío: $addrType${addrTitle.isNotEmpty ? ' ($addrTitle)' : ''}\n'
            'Receptor: ${recipientName.isNotEmpty ? recipientName : 'N/A'}${recipientPhone.isNotEmpty ? ' · Tel: $recipientPhone' : ''}\n'
            'Ubicación: ${city.isNotEmpty || state.isNotEmpty ? '$city, $state' : 'N/A'}\n'
            '${addrType == 'Oficina Zoom' ? 'Agencia Zoom: ${agencyCode.isNotEmpty ? agencyCode : 'N/A'}' : 'Dirección: ${streetAddress.isNotEmpty ? streetAddress : 'N/A'}${addrRef.isNotEmpty ? ' (Ref: $addrRef)' : ''}'}'
        : 'Dirección de Envío: ${shippingAddressSummary ?? 'No especificada'}';

    final detailsText = 'Equipo: $productName\n'
        'Variante / Capacidad: $variantLabel\n'
        'Modalidad: $planText\n'
        'Total Contrato: \$${totalPriceUSD.toStringAsFixed(2)} USD\n'
        '$addressBlock';

    await _sendEmail(
      templateId: _adminNotificationTemplateId,
      templateParams: {
        'to_email': 'clientesneso@gmail.com',
        'subject_title': '📄 NESO — Nuevo Contrato: $productName',
        'client_name': clientName,
        'client_email': clientEmail,
        'details': detailsText,
        'amount_usd': amountUSD.toStringAsFixed(2),
        'amount_ves': amountVES.toStringAsFixed(2),
        'payment_method': paymentMethod,
        'reference': reference,
      },
    );
  }

  static Future<void> _sendEmail({
    required String templateId,
    required Map<String, dynamic> templateParams,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          'origin': 'http://localhost',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'service_id': _serviceId,
          'template_id': templateId,
          'user_id': _publicKey,
          'template_params': templateParams,
        }),
      );

      if (response.statusCode != 200) {
        print(
          '❌ Error al enviar correo administrativo [Status ${response.statusCode}]: ${response.body}',
        );
      } else {
        print('✅ Correo administrativo enviado con éxito.');
      }
    } catch (e) {
      print('❌ Excepción crítica al enviar correo: $e');
    }
  }
}
